--!strict
-- Combate de cada jugador en el servidor (fase 3, Alucard): las dos pistolas, el sangrado y la Q/E/F. El cliente solo
-- pide; aquí se valida todo (tipos, tope de peticiones, cadencia, munición, enfriamientos, alcance, apunte y paredes)
-- y se aplica el daño. Opción 1 del diseño: el cliente dice a qué enemigo le dio y el servidor lo revisa
-- (HitValidation + raycast contra el mapa).
-- Sigue a Shooting.cs y PlayerAbilities.cs de Unity sin los bonos del árbol (fase 6). Mejoras de arma en nivel 0.
-- Estado para el cliente en atributos del jugador: Municion1, Municion2, Recargando, Rango1..3, ListoEn1..3 (tiempo de
-- workspace:GetServerTimeNow()), Niebla, Definitiva, ImpactosRechazados.
-- Solo en Studio: workspace.RangosDePrueba ("q,e,f", p. ej. "3,3,1") y workspace.NivelSangradoDePrueba reemplazan a
-- los del perfil en la partida, sin guardarlos; workspace.MultiplicadorDanoDePrueba multiplica el daño.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared.Data.GameData)
local AbilityDefinition = require(Shared.Data.AbilityDefinition)
local WeaponDefinition = require(Shared.Data.WeaponDefinition)
local AbilityCharges = require(Shared.Rules.AbilityCharges)
local TimedEffect = require(Shared.Rules.TimedEffect)
local BleedStacks = require(Shared.Rules.BleedStacks)
local PistolState = require(Shared.Rules.PistolState)
local HitValidation = require(Shared.Rules.HitValidation)
local AlucardKit = require(Shared.Rules.AlucardKit)
local RateLimiter = require(Shared.Rules.RateLimiter)
local Progression = require(Shared.Rules.Progression)
local Remotes = require(Shared.Net.Remotes)
local Units = require(Shared.Util.Units)
local Mathf = require(Shared.Util.Mathf)

local Server = script.Parent.Parent
local EnemyService = require(Server.Enemies.EnemyService)
local RoundService = require(Server.Round.RoundService)
local PlayerData = require(Server.Save.PlayerData)
local PlayerLife = require(script.Parent.PlayerLife)

local PlayerCombat = {}

PlayerCombat.CharacterId = "alucard" -- fase 3: solo Alucard
PlayerCombat.WeaponLevel = 0 -- las mejoras de arma son de la partida (D65) y llegan en la fase 6
PlayerCombat.FireTolerance = 0.05 -- segundos de margen en la cadencia (jitter de la red)

type Combat = {
	Pistol: PistolState.PistolState,
	Damage: number,
	PerStack: number,
	BleedCap: number,
	Abilities: { any }, -- definiciones de Q, E, F
	Ranks: { number },
	Charges: { AbilityCharges.AbilityCharges },
	Mist: TimedEffect.TimedEffect,
	Ult: TimedEffect.TimedEffect,
	UltRank: number,
	RiverNext: number,
	Limits: { Fire: RateLimiter.RateLimiter, Cast: RateLimiter.RateLimiter, Reload: RateLimiter.RateLimiter },
	Published: { [string]: any },
}

local combats: { [Player]: Combat } = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function weapon()
	return GameData.Weapon("Pistola")
end

-- Rangos de Q/E/F y nivel de sangrado: los del perfil (topados por el nivel del personaje) o los de prueba en Studio.
local function ranksOf(player: Player, abilities: { any }): ({ number }, number)
	local data = PlayerData.Get(player)
	local save = data and data.characters and data.characters[PlayerCombat.CharacterId]
	local ranks = { 0, 0, 0 }
	local bleedLevel = 1
	if save then
		for slot = 1, 3 do
			local ability = abilities[slot]
			local rank = save.abilityRanks and save.abilityRanks[slot] or 0
			ranks[slot] = if ability
				then math.min(rank, Progression.RankCapForLevel(ability.kind, save.level or 1))
				else 0
		end
		bleedLevel = save.bleedLevel or 1
	end
	if RunService:IsStudio() then
		local testRanks = workspace:GetAttribute("RangosDePrueba")
		if type(testRanks) == "string" then
			local slot = 0
			for value in string.gmatch(testRanks, "[^,]+") do
				slot += 1
				local ability = abilities[slot]
				local rank = tonumber(value)
				if ability and rank then
					ranks[slot] = math.clamp(math.floor(rank), 0, Progression.MaxRank(ability.kind))
				end
			end
		end
		local testBleed = workspace:GetAttribute("NivelSangradoDePrueba")
		if type(testBleed) == "number" then
			bleedLevel = math.max(1, math.floor(testBleed))
		end
	end
	return ranks, bleedLevel
end

local function newCombat(player: Player): Combat
	local w = weapon()
	local level = PlayerCombat.WeaponLevel
	local def = GameData.Character(PlayerCombat.CharacterId)
	local abilities = {}
	for slot, id in def.abilities do
		abilities[slot] = GameData.Ability(id)
	end
	local ranks, bleedLevel = ranksOf(player, abilities)
	local damage = WeaponDefinition.DamageAt(w, level)
	-- Solo en Studio: MultiplicadorDanoDePrueba multiplica el daño de la bala (para probar jefes sin el árbol).
	local testMultiplier = workspace:GetAttribute("MultiplicadorDanoDePrueba")
	if RunService:IsStudio() and type(testMultiplier) == "number" and testMultiplier > 0 then
		damage = math.max(1, math.floor(damage * testMultiplier))
	end
	local t = now()
	local charges = {}
	for slot = 1, 3 do
		local c = AbilityCharges.new()
		local ability = abilities[slot]
		c:Configure(
			1,
			if ability then AbilityDefinition.CooldownAt(ability, math.max(1, ranks[slot])) else 0,
			t
		)
		charges[slot] = c
	end
	return {
		Pistol = PistolState.new(
			WeaponDefinition.FireRateAt(w, level),
			WeaponDefinition.ReloadTimeAt(w, level),
			w.ammoFillPoint,
			w.barrels,
			w.magazineSize
		),
		Damage = damage,
		PerStack = BleedStacks.DamagePerStack(damage),
		BleedCap = BleedStacks.CapForLevel(bleedLevel),
		Abilities = abilities,
		Ranks = ranks,
		Charges = charges,
		Mist = TimedEffect.new(),
		Ult = TimedEffect.new(),
		UltRank = 0,
		RiverNext = math.huge,
		Limits = {
			Fire = RateLimiter.new(15, 5),
			Cast = RateLimiter.new(5, 3),
			Reload = RateLimiter.new(2, 2),
		},
		Published = {},
	}
end

local function combatOf(player: Player): Combat?
	local combat = combats[player]
	if combat == nil and PlayerData.Get(player) ~= nil then
		combat = newCombat(player)
		combats[player] = combat
	end
	return combat
end

local function setAttribute(player: Player, combat: Combat, name: string, value: any)
	if combat.Published[name] ~= value then
		combat.Published[name] = value
		player:SetAttribute(name, value)
	end
end

local function publish(player: Player, combat: Combat, t: number)
	local magazines = combat.Pistol:Magazines()
	setAttribute(player, combat, "Municion1", magazines:AmmoOf(1))
	setAttribute(player, combat, "Municion2", magazines:AmmoOf(2))
	setAttribute(player, combat, "Recargando", combat.Pistol:IsReloading())
	for slot = 1, 3 do
		setAttribute(player, combat, `Rango{slot}`, combat.Ranks[slot])
		local charges = combat.Charges[slot]
		local ready = if charges:Available(t) > 0 then 0 else t + charges:RechargeRemaining(t)
		setAttribute(player, combat, `ListoEn{slot}`, ready)
	end
	setAttribute(player, combat, "Niebla", combat.Mist:IsActive(t))
	setAttribute(player, combat, "Definitiva", combat.Ult:IsActive(t))
end

local function reject(player: Player)
	player:SetAttribute(
		"ImpactosRechazados",
		((player:GetAttribute("ImpactosRechazados") :: number?) or 0) + 1
	)
end

local function headOf(player: Player): BasePart?
	local model = player.Character
	local head = model and model:FindFirstChild("Head")
	return if head and head:IsA("BasePart") then head else nil
end

local mapParams = RaycastParams.new()
mapParams.FilterType = Enum.RaycastFilterType.Include
mapParams.IgnoreWater = true

-- El enemigo que dice el cliente, si el impacto es creíble y no hay una pared entre medio.
local function validTarget(
	player: Player,
	origin: Vector3,
	direction: Vector3,
	enemyId: number?,
	rangeMeters: number
): EnemyService.Enemy?
	if enemyId == nil then
		return nil
	end
	local enemy = EnemyService.Get(enemyId)
	local head = headOf(player)
	if enemy == nil or head == nil then
		return nil -- murió entre el disparo y la petición: la bala se gastó y no pasa nada más
	end
	local ok = HitValidation.Check({
		Origin = origin,
		Direction = direction,
		Head = head.Position,
		Target = enemy.Position,
		Radius = enemy.HitRadius,
		Range = Units.ToStuds(rangeMeters),
	})
	if not ok then
		reject(player)
		return nil
	end
	-- Las paredes se miran desde la cabeza que conoce el servidor, no desde el origen del cliente: ese puede estar hasta
	-- HitValidation.MaxOriginOffset studs corrido, y con eso un tramposo lo pondría al otro lado de una pared delgada.
	local blockout = workspace:FindFirstChild("Blockout")
	if blockout then
		mapParams.FilterDescendantsInstances = { blockout }
		local toEnemy = enemy.Position - head.Position
		local wall = workspace:Raycast(
			head.Position,
			Mathf.Normalize(toEnemy) * math.max(0, toEnemy.Magnitude - enemy.HitRadius),
			mapParams
		)
		if wall then
			reject(player)
			return nil
		end
	end
	return enemy
end

local function canAct(player: Player, combat: Combat, t: number): boolean
	return RoundService.IsStarted() and not PlayerLife.IsDown(player) and not combat.Mist:IsActive(t)
end

local function ultimateIfActive(combat: Combat, t: number): any?
	return if combat.Ult:IsActive(t) then combat.Abilities[3] else nil
end

-- Bala básica que pegó: daño, sangrado y, con la definitiva, explosión y robo de vida (AfterBulletHit de Unity).
local function bulletHit(player: Player, combat: Combat, enemy: EnemyService.Enemy, t: number)
	local ult = ultimateIfActive(combat, t)
	local hit = AlucardKit.BulletHit(weapon(), PlayerCombat.WeaponLevel, ult)
	local center = enemy.Position
	local id = enemy.Id
	EnemyService.Damage(id, combat.Damage)
	EnemyService.ApplyBleed(id, hit.Stacks, combat.BleedCap, combat.PerStack)
	if ult then
		local neighbours = EnemyService.InRadius(center, Units.ToStuds(hit.SplashRadius), id)
		for _, other in neighbours do
			EnemyService.Damage(other, hit.Splash)
			EnemyService.ApplyBleed(other, hit.SplashStacks, combat.BleedCap, combat.PerStack)
		end
		-- Como en Unity, del daño nominal (no del que alcanzó a quitar) aunque el enemigo muera o sea invulnerable.
		local direct = AlucardKit.DirectDamage(combat.Damage, hit.Splash, #neighbours)
		PlayerLife.Heal(player, AlucardKit.LifeSteal(ult, combat.UltRank, direct))
	end
end

local function onFire(player: Player, origin: any, direction: any, enemyId: any)
	local combat = combatOf(player)
	local t = now()
	if combat == nil or not combat.Limits.Fire:Allow(os.clock()) then
		return
	end
	if
		not RateLimiter.IsFiniteVector(origin)
		or not RateLimiter.IsFiniteVector(direction)
		or not RateLimiter.IsEnemyId(enemyId)
	then
		return
	end
	if not canAct(player, combat, t) then
		return
	end
	combat.Pistol:Update(t)
	local fired = combat.Pistol:TryFire(t, PlayerCombat.FireTolerance)
	if fired then
		local enemy = validTarget(player, origin, direction, enemyId, weapon().range)
		if enemy then
			bulletHit(player, combat, enemy, t)
		end
	end
	publish(player, combat, t)
end

local function onReload(player: Player)
	local combat = combatOf(player)
	if combat == nil or not combat.Limits.Reload:Allow(os.clock()) then
		return
	end
	local t = now()
	if not PlayerLife.IsDown(player) and not combat.Mist:IsActive(t) then
		combat.Pistol:Update(t)
		combat.Pistol:TryReload(t)
		publish(player, combat, t)
	end
end

local function rootPosition(player: Player): Vector3?
	local model = player.Character
	local root = model and model:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

local function bleedAround(combat: Combat, center: Vector3, radiusMeters: number, stacks: number)
	for _, id in EnemyService.InRadius(center, Units.ToStuds(radiusMeters)) do
		EnemyService.ApplyBleed(id, stacks, combat.BleedCap, combat.PerStack)
	end
end

local function onCast(player: Player, slot: any, origin: any, direction: any, enemyId: any)
	local combat = combatOf(player)
	if combat == nil or not combat.Limits.Cast:Allow(os.clock()) or not RateLimiter.IsSlot(slot) then
		return
	end
	local t = now()
	local ability = combat.Abilities[slot]
	local rank = combat.Ranks[slot]
	if ability == nil or rank < 1 or not canAct(player, combat, t) then
		return
	end
	if combat.Charges[slot]:Available(t) <= 0 then
		return
	end

	if ability.kind == "HeavyShot" then
		if
			not RateLimiter.IsFiniteVector(origin)
			or not RateLimiter.IsFiniteVector(direction)
			or not RateLimiter.IsEnemyId(enemyId)
		then
			return
		end
		combat.Charges[slot]:TryUse(t)
		local enemy = validTarget(player, origin, direction, enemyId, ability.range)
		if enemy then
			local damage = AlucardKit.HeavyShotDamage(ability, combat.Damage, rank)
			EnemyService.Damage(enemy.Id, damage)
			EnemyService.ApplyBleed(enemy.Id, ability.bleedStacks, combat.BleedCap, combat.PerStack)
			local ult = ultimateIfActive(combat, t)
			if ult then
				PlayerLife.Heal(player, AlucardKit.LifeSteal(ult, combat.UltRank, damage)) -- nominal, como en Unity
			end
		end
	elseif ability.kind == "Mist" then
		combat.Charges[slot]:TryUse(t)
		combat.Mist:Start(t, AbilityDefinition.DurationAt(ability, rank))
		PlayerLife.SetInvulnerable(player, true)
		PlayerLife.SetSpeedMultiplier(player, AbilityDefinition.SpeedMultiplierAt(ability, rank))
		local position = rootPosition(player)
		if position then
			bleedAround(combat, position, ability.radius, ability.bleedStacks)
		end
	elseif ability.kind == "Ultimate" then
		combat.Charges[slot]:TryUse(t)
		combat.Ult:Start(t, AbilityDefinition.DurationAt(ability, rank))
		combat.UltRank = rank
		combat.RiverNext = t + ability.riverTickSeconds
	end
	publish(player, combat, t)
end

local function endMist(player: Player, combat: Combat)
	combat.Mist:Cancel()
	PlayerLife.SetInvulnerable(player, false)
	PlayerLife.SetSpeedMultiplier(player, 1)
end

local function step()
	local t = now()
	for player, combat in combats do
		combat.Pistol:Update(t)
		if combat.Mist:TryFinish(t) then
			endMist(player, combat)
		end
		local ult = combat.Abilities[3]
		if combat.Ult:IsActive(t) and ult then
			if t >= combat.RiverNext then
				combat.RiverNext = t + ult.riverTickSeconds
				local position = rootPosition(player)
				if position and not PlayerLife.IsDown(player) then -- caído no ataca
					bleedAround(combat, position, ult.radius, ult.bleedStacks)
				end
			end
		else
			combat.Ult:TryFinish(t)
		end
		publish(player, combat, t)
	end
end

-- Rehace el estado de todos (cargadores y cargas llenas, sin niebla ni definitiva) al reiniciar la partida.
local function resetAll()
	for player, combat in combats do
		if combat.Mist:IsActive(now()) then
			endMist(player, combat)
		end
		combats[player] = newCombat(player)
	end
	PlayerLife.ResetAll()
end

function PlayerCombat.Start()
	Remotes.Get("Fire").OnServerEvent:Connect(onFire)
	Remotes.Get("Reload").OnServerEvent:Connect(onReload)
	Remotes.Get("CastAbility").OnServerEvent:Connect(onCast)
	EnemyService.PlayerHit:Connect(function(player: Player, damage: number)
		PlayerLife.Damage(player, damage)
	end)
	RoundService.Restarted:Connect(resetAll)
	Players.PlayerRemoving:Connect(function(player)
		combats[player] = nil
	end)
	PlayerData.Loaded:Connect(function(player: Player)
		combatOf(player)
	end)
	for _, player in Players:GetPlayers() do -- los que cargaron su perfil antes de que esto arrancara
		combatOf(player)
	end
	RunService.Heartbeat:Connect(step)
end

return PlayerCombat
