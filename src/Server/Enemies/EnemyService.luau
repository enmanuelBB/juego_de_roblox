--!strict
-- La horda en el servidor. Sale del prototipo de la fase 2: los enemigos son posiciones sin Humanoid ni piezas
-- (barato), caminan por un campo de flujo hasta el portón, se separan, se apilan estilo Megabonk (EnemyStackRules) y
-- sus posiciones van a los clientes empaquetadas (HordeSnapshot) a 15 Hz.
-- Fase 3: vida, sangrado (BleedStacks), muerte, golpes al portón y al jugador al alcance sin detenerse (D11).
-- Fase 4 (como EnemyAI.cs de Unity): persiguen al jugador de pie más cercano que esté delante y se cansan
-- (ChaseRules); los de distancia (Lanzador, Tirador) se detienen a su alcance y disparan proyectiles (los lanza
-- ProjectileService por SetLauncher); y los ganchos que usan los jefes (BossBrain): controlarlos, moverlos a la
-- fuerza, enfurecer, invulnerabilidad y resucitar (SetLethalHandler).
-- Fase 5 (Guts y Frieren): aturdir (StunRules.StunTimer: quieto y sin atacar; los jefes son inmunes), ralentizar
-- (SlowRules) y quemar (BurnState), como ApplyStun/ApplySlow/ApplyBurn de EnemyAI.cs; y las búsquedas de área que usan
-- los kits (InCone con MeleeCone, AlongBeam con BeamHits).
-- Mide su tiempo por paso en atributos de workspace: HordaServidorMs (promedio) y HordaServidorMaxMs (peor, 2 s).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared.Data.GameData)
local EnemyDefinition = require(Shared.Data.EnemyDefinition)
local FlowField = require(Shared.Rules.FlowField)
local EnemyStackRules = require(Shared.Rules.EnemyStackRules)
local SpawnArea = require(Shared.Rules.SpawnArea)
local BleedStacks = require(Shared.Rules.BleedStacks)
local ChaseRules = require(Shared.Rules.ChaseRules)
local ProjectileMath = require(Shared.Rules.ProjectileMath)
local StunRules = require(Shared.Rules.StunRules)
local SlowRules = require(Shared.Rules.SlowRules)
local BurnState = require(Shared.Rules.BurnState)
local MeleeCone = require(Shared.Rules.MeleeCone)
local BeamHits = require(Shared.Rules.BeamHits)
local HordeSnapshot = require(Shared.Net.HordeSnapshot)
local Remotes = require(Shared.Net.Remotes)
local Units = require(Shared.Util.Units)
local Mathf = require(Shared.Util.Mathf)
local Signal = require(ReplicatedStorage.Packages.Signal)

local EnemyService = {}

export type Enemy = {
	Id: number,
	Def: any,
	Kind: number,
	Health: number,
	MaxHealth: number,
	HealthScale: number,
	Position: Vector3, -- centro del cuerpo, studs
	HitRadius: number, -- studs
	BodyRadius: number, -- studs, en planta
	Bleed: BleedStacks.BleedStacks,
	-- internos
	_x: number,
	_z: number,
	_lift: number,
	_fly: number,
	_halfHeight: number,
	_speed: number,
	_perStack: number,
	_atGate: boolean,
	_gateTimer: number,
	_playerTimer: number,
	_shootTimer: number,
	_chase: ChaseRules.Chase,
	_controlled: boolean,
	_speedMultiplier: number,
	_damageMultiplier: number,
	_invulnerableUntil: number,
	_stun: StunRules.StunTimer,
	_slowMultiplier: number,
	_slowUntil: number,
	_burn: BurnState.BurnState,
	_body: EnemyStackRules.StackBody,
	_dead: boolean,
}

export type Map = { Ground: BasePart, Gate: BasePart, SpawnZone: BasePart, Blocked: { BasePart } }
export type Target = { Player: Player, Position: Vector3 }
-- (origen, punto apuntado, velocidad del objetivo, velocidad m/s, tamaño m, daño, al portón, de jefe)
export type Launcher = (Vector3, Vector3, Vector3, number, number, number, boolean, boolean) -> ()

-- Señales: Spawned(id, def), Died(id, def, posición en studs), GateHit(damage), PlayerHit(player, damage).
EnemyService.Spawned = Signal.new()
EnemyService.Died = Signal.new()
EnemyService.GateHit = Signal.new()
EnemyService.PlayerHit = Signal.new()

local PLAYER_RADIUS = 1 -- studs (medio ancho del personaje de Roblox)
local MAX_LIFT = Units.ToStuds(8)
local SEND_INTERVAL = 1 / 15
local SEPARATION_CELL = 4

local list: { Enemy } = {}
local byId: { [number]: Enemy } = {}
local nextId = 1
local kinds: { string } = {}
local kindIndex: { [string]: number } = {}
local paused = false
local started = false
local launcher: Launcher? = nil
local lethalHandler: ((number) -> number?)? = nil

local field: FlowField.FlowField
local floorY = 0
local spawnCenter = Vector2.zero
local spawnSize = Vector2.zero
local gateCenter = Vector3.zero
local gateSize = Vector3.zero

-- ---------------------------------------------------------------- mapa

local function rectOf(part: BasePart): FlowField.Rect
	local half = part.Size / 2
	return {
		Min = Vector2.new(part.Position.X - half.X, part.Position.Z - half.Z),
		Max = Vector2.new(part.Position.X + half.X, part.Position.Z + half.Z),
	}
end

function EnemyService.Start(map: Map)
	assert(not started, "EnemyService.Start se llamó dos veces")
	started = true

	floorY = map.Ground.Position.Y + map.Ground.Size.Y / 2
	spawnCenter = Vector2.new(map.SpawnZone.Position.X, map.SpawnZone.Position.Z)
	spawnSize = Vector2.new(map.SpawnZone.Size.X - 6, map.SpawnZone.Size.Z - 6)
	gateCenter = map.Gate.Position
	gateSize = map.Gate.Size

	local blocked: { FlowField.Rect } = {}
	for _, part in map.Blocked do
		table.insert(blocked, rectOf(part))
	end
	local bodyRadius = Units.ToStuds(0.5)
	local gate = map.Gate
	local gateFront = gate.Position.Z + gate.Size.Z / 2 + bodyRadius
	local goal: FlowField.Rect = {
		Min = Vector2.new(gate.Position.X - gate.Size.X / 2 + bodyRadius, gateFront),
		Max = Vector2.new(gate.Position.X + gate.Size.X / 2 - bodyRadius, gateFront + 4),
	}
	local groundRect = rectOf(map.Ground)
	local buildStart = os.clock()
	field = FlowField.new({
		Min = groundRect.Min,
		Max = groundRect.Max,
		CellSize = 2,
		Blocked = blocked,
		Goals = { goal },
		Margin = bodyRadius,
	})
	print(string.format("[Enemigos] Campo de flujo listo en %.1f ms", (os.clock() - buildStart) * 1000))

	EnemyService._connect()
end

-- Quién lanza los proyectiles de los enemigos a distancia (ProjectileService; evita un require circular).
function EnemyService.SetLauncher(fn: Launcher)
	launcher = fn
end

-- Al llegar a 0 de vida: si `fn` devuelve una vida, el enemigo se levanta con ella en vez de morir (resucitar).
function EnemyService.SetLethalHandler(fn: (number) -> number?)
	lethalHandler = fn
end

-- Centro y tamaño del portón (studs).
function EnemyService.Gate(): (Vector3, Vector3)
	return gateCenter, gateSize
end

-- Jugadores de pie con personaje (los caídos no son objetivo).
function EnemyService.Players(): { Target }
	local out = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") and player:GetAttribute("Caido") ~= true then
			table.insert(out, { Player = player, Position = root.Position })
		end
	end
	return out
end

-- ---------------------------------------------------------------- altas, bajas y consultas

local function kindOf(id: string): number
	local existing = kindIndex[id]
	if existing then
		return existing
	end
	table.insert(kinds, id)
	local index = #kinds
	kindIndex[id] = index
	ReplicatedStorage:SetAttribute("HordaTipos", HttpService:JSONEncode(kinds))
	return index
end

local function takeId(): number
	for _ = 1, 65535 do
		local id = nextId
		nextId = nextId % 65535 + 1
		if byId[id] == nil then
			return id
		end
	end
	error("EnemyService: no quedan ids libres")
end

-- Hace aparecer un enemigo (en la zona de aparición, o en `at` si se da: invocaciones). Devuelve su id de red.
function EnemyService.Spawn(enemyId: string, healthScale: number, at: Vector2?): number
	local def = GameData.Enemy(enemyId)
	assert(def, `EnemyService.Spawn: no existe el enemigo {enemyId}`)
	local scale = EnemyDefinition.BodyScale(def)
	local size = EnemyDefinition.BodySizeMeters(def)
	local point = at or SpawnArea.PointIn(spawnCenter, spawnSize, math.random(), math.random())
	if field:Distance(point) == nil then -- una invocación dentro de un obstáculo aparece en la zona de aparición
		point = SpawnArea.PointIn(spawnCenter, spawnSize, math.random(), math.random())
	end
	local health = math.max(1, Mathf.RoundToInt(def.maxHealth * healthScale))
	local bodyRadius = Units.ToStuds(0.5 * scale)
	local enemy: Enemy = {
		Id = takeId(),
		Def = def,
		Kind = kindOf(enemyId),
		Health = health,
		MaxHealth = health,
		HealthScale = healthScale,
		Position = Vector3.zero,
		HitRadius = Units.ToStuds(EnemyDefinition.HitRadiusMeters(def)),
		BodyRadius = bodyRadius,
		Bleed = BleedStacks.new(),
		_x = point.X,
		_z = point.Y,
		_lift = 0,
		_fly = if EnemyDefinition.Flies(def) then Units.ToStuds(def.flyHeight) else 0,
		_halfHeight = Units.ToStuds(size.Y) / 2,
		_speed = Units.ToStuds(def.speed),
		_perStack = 0,
		_atGate = false,
		_gateTimer = 0,
		_playerTimer = 0,
		_shootTimer = 0,
		_chase = ChaseRules.new(),
		_controlled = false,
		_speedMultiplier = 1,
		_damageMultiplier = 1,
		_invulnerableUntil = 0,
		_stun = StunRules.StunTimer.new(),
		_slowMultiplier = 1,
		_slowUntil = 0,
		_burn = BurnState.new(),
		_body = {
			Position = point,
			Radius = bodyRadius,
			Height = Units.ToStuds(size.Y),
			Lift = 0,
			Priority = 0,
			CanClimb = not EnemyDefinition.IsBoss(def) and not EnemyDefinition.Flies(def),
			CanSupport = not EnemyDefinition.Flies(def),
		},
		_dead = false,
	}
	enemy.Position = Vector3.new(enemy._x, floorY + enemy._fly + enemy._halfHeight, enemy._z)
	table.insert(list, enemy)
	byId[enemy.Id] = enemy
	EnemyService.Spawned:Fire(enemy.Id, def)
	return enemy.Id
end

-- El enemigo vivo con ese id de red, o nil.
function EnemyService.Get(id: number): Enemy?
	return byId[id]
end

function EnemyService.Alive(): number
	local count = 0
	for _, enemy in list do
		if not enemy._dead then
			count += 1
		end
	end
	return count
end

function EnemyService.HealthFraction(id: number): number
	local enemy = byId[id]
	return if enemy then enemy.Health / math.max(1, enemy.MaxHealth) else 0
end

-- Quita la vida. Devuelve el daño hecho de verdad. Si llega a 0, muere (señal Died) salvo que resucite.
function EnemyService.Damage(id: number, amount: number): number
	local enemy = byId[id]
	if enemy == nil or enemy._dead or amount <= 0 or os.clock() < enemy._invulnerableUntil then
		return 0
	end
	local dealt = math.min(enemy.Health, math.floor(amount))
	enemy.Health -= dealt
	if enemy.Health <= 0 then
		local revived = if lethalHandler then lethalHandler(id) else nil
		if revived and revived > 0 then
			enemy.Health = math.min(enemy.MaxHealth, math.floor(revived))
			return dealt
		end
		enemy._dead = true
		byId[id] = nil
		EnemyService.Died:Fire(id, enemy.Def, enemy.Position)
	end
	return dealt
end

-- Suma pilas de sangrado (hasta `cap`). Cada tick hace `pilas x perStack`; se queda con el perStack más alto recibido.
function EnemyService.ApplyBleed(id: number, stacks: number, cap: number, perStack: number)
	local enemy = byId[id]
	if enemy == nil or enemy._dead or stacks <= 0 then
		return
	end
	enemy.Bleed:Add(stacks, cap)
	enemy._perStack = math.max(enemy._perStack, perStack)
end

-- Ids de los enemigos vivos cuyo cuerpo toca el círculo (plano XZ), sin `exclude`.
function EnemyService.InRadius(center: Vector3, radius: number, exclude: number?): { number }
	local found = {}
	for _, enemy in list do
		if not enemy._dead and enemy.Id ~= exclude then
			local dx, dz = enemy._x - center.X, enemy._z - center.Z
			local reach = radius + enemy.BodyRadius
			if dx * dx + dz * dz <= reach * reach then
				table.insert(found, enemy.Id)
			end
		end
	end
	return found
end

-- Ids de los enemigos vivos dentro del cono horizontal (MeleeCone, con el radio del cuerpo), en studs.
function EnemyService.InCone(origin: Vector3, forward: Vector3, range: number, arcDegrees: number): { number }
	local found = {}
	for _, enemy in list do
		if
			not enemy._dead
			and MeleeCone.Contains(origin, forward, enemy.Position, range, arcDegrees, enemy.BodyRadius)
		then
			table.insert(found, enemy.Id)
		end
	end
	return found
end

-- Ids de los enemigos vivos que toca un rayo de ese largo y grosor (studs), del más cercano al más lejano.
function EnemyService.AlongBeam(
	origin: Vector3,
	direction: Vector3,
	length: number,
	radius: number
): { number }
	local alive: { Enemy } = {}
	local points: { Vector3 } = {}
	local radii: { number } = {}
	for _, enemy in list do
		if not enemy._dead then
			table.insert(alive, enemy)
			table.insert(points, enemy.Position)
			table.insert(radii, enemy.HitRadius)
		end
	end
	local found = {}
	for _, index in BeamHits.Along(origin, direction, length, radius, points, radii) do
		table.insert(found, alive[index].Id)
	end
	return found
end

-- ---------------------------------------------------------------- efectos de estado (fase 5)

function EnemyService.IsBoss(id: number): boolean
	local enemy = byId[id]
	return enemy ~= nil and EnemyDefinition.IsBoss(enemy.Def)
end

-- Aturde: quieto y sin atacar. Los jefes son inmunes, como EnemyAI.ApplyStun. Uno nuevo nunca acorta el actual.
function EnemyService.Stun(id: number, seconds: number)
	local enemy = byId[id]
	if enemy == nil or enemy._dead or seconds <= 0 or EnemyDefinition.IsBoss(enemy.Def) then
		return
	end
	enemy._stun:Apply(os.clock(), seconds)
end

function EnemyService.IsStunned(id: number): boolean
	local enemy = byId[id]
	return enemy ~= nil and enemy._stun:IsStunned(os.clock())
end

-- Ralentiza (0,4 = 40% más lento). Mientras dura, solo la reemplaza otra igual o más fuerte (SlowRules).
function EnemyService.Slow(id: number, fraction: number, seconds: number)
	local enemy = byId[id]
	if enemy == nil or enemy._dead or fraction <= 0 or seconds <= 0 then
		return
	end
	local now = os.clock()
	local active = now < enemy._slowUntil
	if not SlowRules.ShouldReplace(enemy._slowMultiplier, active, fraction) then
		return
	end
	enemy._slowUntil =
		SlowRules.EndTime(enemy._slowMultiplier, active, enemy._slowUntil, fraction, now, seconds)
	enemy._slowMultiplier = math.clamp(1 - fraction, 0.1, 1)
end

-- Quema o renueva la quemadura (conserva el mayor daño por tick).
function EnemyService.Burn(id: number, seconds: number, damagePerTick: number, tickSeconds: number)
	local enemy = byId[id]
	if enemy == nil or enemy._dead then
		return
	end
	enemy._burn:Apply(seconds, damagePerTick, tickSeconds)
end

-- ---------------------------------------------------------------- ganchos de los jefes (BossBrain)

-- Mientras está controlado la IA no lo mueve ni ataca (la embestida lo mueve por su cuenta).
function EnemyService.SetControlled(id: number, on: boolean)
	local enemy = byId[id]
	if enemy then
		enemy._controlled = on
	end
end

-- Lo mueve en planta (studs) si no entra en un obstáculo.
function EnemyService.MoveForced(id: number, delta: Vector2)
	local enemy = byId[id]
	if enemy == nil then
		return
	end
	local nx, nz = enemy._x + delta.X, enemy._z + delta.Y
	if field:Distance(Vector2.new(nx, nz)) ~= nil then
		enemy._x, enemy._z = nx, nz
		enemy._atGate = field:Distance(Vector2.new(nx, nz)) == 0
	end
end

-- Gana velocidad y daño para siempre (0,4 = +40%), como Enrage de Unity.
function EnemyService.Enrage(id: number, speedBonus: number, damageBonus: number)
	local enemy = byId[id]
	if enemy then
		enemy._speedMultiplier *= 1 + speedBonus
		enemy._damageMultiplier *= 1 + damageBonus
	end
end

function EnemyService.DamageMultiplier(id: number): number
	local enemy = byId[id]
	return if enemy then enemy._damageMultiplier else 1
end

function EnemyService.SetInvulnerable(id: number, seconds: number)
	local enemy = byId[id]
	if enemy then
		enemy._invulnerableUntil = os.clock() + seconds
	end
end

-- Saca a todos sin disparar Died (reiniciar la partida).
function EnemyService.Clear()
	table.clear(list)
	table.clear(byId)
end

-- En pausa no se mueven, no golpean ni sangran (Game Over); se siguen mandando al cliente.
function EnemyService.SetPaused(value: boolean)
	paused = value
end

-- ---------------------------------------------------------------- simulación

local grid: { [number]: { Enemy } } = {}
local targetLifts: { number } = {}
local bodies: { EnemyStackRules.StackBody } = {}

local function separation(enemy: Enemy): (number, number)
	local px, pz = enemy._x, enemy._z
	local cx, cz = math.floor(px / SEPARATION_CELL), math.floor(pz / SEPARATION_CELL)
	local pushX, pushZ = 0, 0
	local minDist = enemy.BodyRadius * 2
	for dx = -1, 1 do
		for dz = -1, 1 do
			local bucket = grid[(cx + dx) * 100000 + (cz + dz)]
			if bucket then
				for _, other in bucket do
					if other ~= enemy then
						local ox, oz = px - other._x, pz - other._z
						local d2 = ox * ox + oz * oz
						if d2 < minDist * minDist and d2 > 1e-6 then
							local d = math.sqrt(d2)
							local strength = (minDist - d) / minDist
							pushX += ox / d * strength
							pushZ += oz / d * strength
						end
					end
				end
			end
		end
	end
	return pushX, pushZ
end

-- Distancia en planta del borde del enemigo al jugador o al portón (como DistanceToEdge de Unity).
local function edgeToPlayer(enemy: Enemy, position: Vector3): number
	return Mathf.Flat(position - Vector3.new(enemy._x, 0, enemy._z)).Magnitude
		- enemy.BodyRadius
		- PLAYER_RADIUS
end

local function edgeToGate(enemy: Enemy): number
	local here = Vector3.new(enemy._x, gateCenter.Y, enemy._z)
	local closest = ProjectileMath.ClosestPointOnBox(here, gateCenter, gateSize)
	return Mathf.Flat(closest - here).Magnitude - enemy.BodyRadius
end

-- Golpe cuerpo a cuerpo al jugador más cercano al alcance, aunque vaya al portón (D11).
local function meleePlayers(enemy: Enemy, players: { Target }, dt: number)
	local reach = Units.ToStuds(enemy.Def.attackReach)
	local nearest: Player? = nil
	local best = reach
	for _, target in players do
		local distance = edgeToPlayer(enemy, target.Position)
		if distance <= best then
			best = distance
			nearest = target.Player
		end
	end
	if nearest == nil then
		enemy._playerTimer = 0
		return
	end
	-- El primer golpe sale al tocarlo; después, uno cada damageInterval.
	if enemy._playerTimer <= 0 then
		EnemyService.PlayerHit:Fire(
			nearest,
			Mathf.RoundToInt(enemy.Def.damageToPlayer * enemy._damageMultiplier)
		)
		enemy._playerTimer = enemy.Def.damageInterval
	end
	enemy._playerTimer -= dt
end

-- A distancia: dispara al jugador al alcance (aunque vaya al portón) o, si llegó, al portón.
local function shoot(enemy: Enemy, players: { Target }, dt: number)
	enemy._shootTimer -= dt
	if enemy._shootTimer > 0 or launcher == nil then
		return
	end
	local def = enemy.Def
	local reach = Units.ToStuds(def.attackReach)
	local origin = enemy.Position + Vector3.new(0, enemy._halfHeight * 0.7, 0)
	local target: Target? = nil
	local best = reach
	for _, candidate in players do
		local distance = edgeToPlayer(enemy, candidate.Position)
		if distance <= best then
			best = distance
			target = candidate
		end
	end
	local damage
	if target then
		local root = target.Player.Character and target.Player.Character:FindFirstChild("HumanoidRootPart")
		local velocity = if root and root:IsA("BasePart") then root.AssemblyLinearVelocity else Vector3.zero
		damage = Mathf.RoundToInt(def.damageToPlayer * enemy._damageMultiplier)
		launcher(
			origin,
			target.Position,
			velocity,
			def.projectileSpeed,
			def.projectileSize,
			damage,
			false,
			false
		)
	elseif edgeToGate(enemy) <= reach then
		local aim = ProjectileMath.ClosestPointOnBox(origin, gateCenter, gateSize)
		damage = Mathf.RoundToInt(def.damageToBase * enemy._damageMultiplier)
		launcher(origin, aim, Vector3.zero, def.projectileSpeed, def.projectileSize, damage, true, false)
	else
		return
	end
	enemy._shootTimer = def.damageInterval
end

local chasePositions: { Vector3 } = {}

local function move(enemy: Enemy, players: { Target }, dt: number)
	local def = enemy.Def
	local here = Vector2.new(enemy._x, enemy._z)
	local speed = enemy._speed * enemy._speedMultiplier * enemy._slowMultiplier

	table.clear(chasePositions)
	for i, target in players do
		chasePositions[i] = target.Position
	end
	local index =
		enemy._chase:Choose(dt, os.clock(), Vector3.new(enemy._x, 0, enemy._z), gateCenter, chasePositions, {
			detectionRange = Units.ToStuds(def.detectionRange),
			directionTolerance = def.directionTolerance,
			chaseGiveUpTime = def.chaseGiveUpTime,
			giveUpCooldown = def.giveUpCooldown,
		})
	local reach = Units.ToStuds(def.attackReach)

	local dir: Vector2
	if index then
		-- Persigue: se detiene a su alcance; si no, va directo (y si el paso cae en un obstáculo, por el campo).
		local player = chasePositions[index]
		if edgeToPlayer(enemy, player) <= reach then
			return
		end
		local flat = Mathf.Normalize(Mathf.Flat(player - Vector3.new(enemy._x, 0, enemy._z)))
		dir = Vector2.new(flat.X, flat.Z)
		if field:Distance(here + dir * speed * dt) == nil then
			dir = field:Direction(here)
		end
		enemy._atGate = false
	else
		-- Al portón: los de distancia se detienen a su alcance; los demás, al llegar (campo de flujo).
		if def.ranged and edgeToGate(enemy) <= reach then
			return
		end
		if field:Distance(here) == 0 then
			if not enemy._atGate then
				enemy._atGate = true
				enemy._gateTimer = 0
			end
			return
		end
		enemy._atGate = false
		dir = field:Direction(here)
	end

	local sx, sz = separation(enemy)
	local nx = enemy._x + (dir.X * speed + sx * 6) * dt
	local nz = enemy._z + (dir.Y * speed + sz * 6) * dt
	if field:Distance(Vector2.new(nx, nz)) ~= nil then -- no se mete en obstáculos
		enemy._x, enemy._z = nx, nz
	end
end

local function step(dt: number)
	-- Limpia los muertos (Damage los marca; aquí se sacan de la lista).
	local write = 0
	for read = 1, #list do
		local enemy = list[read]
		if not enemy._dead then
			write += 1
			list[write] = enemy
		end
	end
	for i = #list, write + 1, -1 do
		list[i] = nil
	end

	if paused then
		return
	end

	table.clear(grid)
	for _, enemy in list do
		local key = math.floor(enemy._x / SEPARATION_CELL) * 100000 + math.floor(enemy._z / SEPARATION_CELL)
		local bucket = grid[key]
		if bucket then
			table.insert(bucket, enemy)
		else
			grid[key] = { enemy }
		end
	end

	local players = EnemyService.Players()
	local now = os.clock()
	for _, enemy in list do
		-- Termina la ralentización: vuelve a su velocidad normal.
		if enemy._slowUntil > 0 and now >= enemy._slowUntil then
			enemy._slowUntil = 0
			enemy._slowMultiplier = 1
		end
		-- Aturdido: quieto y sin atacar (ni al portón, ni al jugador, ni a distancia).
		if not enemy._controlled and not enemy._stun:IsStunned(now) then
			move(enemy, players, dt)
			if enemy.Def.ranged then
				shoot(enemy, players, dt)
			else
				meleePlayers(enemy, players, dt)
				if enemy._atGate then
					enemy._gateTimer -= dt
					if enemy._gateTimer <= 0 then
						EnemyService.GateHit:Fire(
							Mathf.RoundToInt(enemy.Def.damageToBase * enemy._damageMultiplier)
						)
						enemy._gateTimer += enemy.Def.damageInterval
					end
				end
			end
		end

		local ticks = enemy.Bleed:Advance(dt)
		if ticks > 0 then
			EnemyService.Damage(enemy.Id, ticks * enemy.Bleed:TickDamage(enemy._perStack))
		end
		if enemy._burn:IsBurning() and not enemy._dead then
			local burnTicks = enemy._burn:Advance(dt)
			local perTick = enemy._burn:DamagePerTick()
			for _ = 1, burnTicks do
				if enemy._dead then
					break
				end
				EnemyService.Damage(enemy.Id, perTick)
			end
		end

		local body = enemy._body
		body.Position = Vector2.new(enemy._x, enemy._z)
		body.Lift = enemy._lift
		body.Priority = field:Distance(body.Position) or 0
	end

	table.clear(bodies)
	for i, enemy in list do
		bodies[i] = enemy._body
	end
	EnemyStackRules.TargetLifts(bodies, 0.8, MAX_LIFT, targetLifts, #bodies)
	for i, enemy in list do
		enemy._lift =
			EnemyStackRules.Step(enemy._lift, targetLifts[i], dt, Units.ToStuds(6), Units.ToStuds(10))
		enemy.Position =
			Vector3.new(enemy._x, floorY + enemy._fly + enemy._lift + enemy._halfHeight, enemy._z)
	end
end

local frame = 0
local function send(remote: UnreliableRemoteEvent)
	frame = (frame + 1) % 65536
	local entries: { HordeSnapshot.Entry } = table.create(#list)
	for _, enemy in list do
		if not enemy._dead then
			table.insert(entries, {
				Id = enemy.Id,
				Kind = enemy.Kind,
				X = enemy._x,
				Z = enemy._z,
				Lift = enemy._lift + enemy._fly,
			})
		end
	end
	for _, packet in HordeSnapshot.Encode(entries, frame) do
		remote:FireAllClients(packet)
	end
end

function EnemyService._connect()
	local remote = Remotes.HordeSnapshot()
	local sendTimer = 0
	local stepTimes: { number } = {}
	local reportTimer = 0

	RunService.Heartbeat:Connect(function(dt: number)
		local start = os.clock()
		debug.profilebegin("Enemigos")
		step(dt)
		sendTimer += dt
		if sendTimer >= SEND_INTERVAL then
			sendTimer -= SEND_INTERVAL
			send(remote)
		end
		debug.profileend()
		table.insert(stepTimes, (os.clock() - start) * 1000)

		reportTimer += dt
		if reportTimer >= 2 then
			reportTimer = 0
			local sum, worst = 0, 0
			for _, ms in stepTimes do
				sum += ms
				worst = math.max(worst, ms)
			end
			workspace:SetAttribute("HordaServidorMs", math.round(sum / math.max(1, #stepTimes) * 100) / 100)
			workspace:SetAttribute("HordaServidorMaxMs", math.round(worst * 100) / 100)
			table.clear(stepTimes)
		end
	end)
end

return EnemyService
