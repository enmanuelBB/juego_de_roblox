--!strict
-- PROTOTIPO DE LA HORDA (fase 2 del plan): ¿aguanta Roblox ~150 enemigos? El servidor simula a los enemigos como
-- posiciones (sin Humanoid, que es caro): caminan por un campo de flujo hasta el portón, se separan entre ellos, se
-- apilan estilo Megabonk (EnemyStackRules) y atacan el portón. Las posiciones van al cliente empaquetadas
-- (HordeSnapshot) por un UnreliableRemoteEvent a 15 Hz; el cliente solo dibuja (Client/HordeRenderer).
--
-- Solo corre en Studio y con el atributo `PrototipoHorda = true` en Workspace. `HordaObjetivo` (número) fija cuántos
-- enemigos vivos mantener (por defecto 150): los que llevan un rato atacando el portón vuelven a la zona de aparición,
-- para que la carga sea constante. Mide el tiempo del servidor y lo deja en atributos de Workspace:
-- HordaVivos, HordaServidorMs (promedio por paso) y HordaServidorMaxMs (el peor paso de los últimos 2 s).
-- Usa el mapa de prueba (modelo Workspace.Blockout, ver la decisión D64).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

if not RunService:IsStudio() or workspace:GetAttribute("PrototipoHorda") ~= true then
	return
end

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared.Data.GameData)
local EnemyDefinition = require(Shared.Data.EnemyDefinition)
local FlowField = require(Shared.Rules.FlowField)
local EnemyStackRules = require(Shared.Rules.EnemyStackRules)
local RoundPlanner = require(Shared.Rules.RoundPlanner)
local WaveBuilder = require(Shared.Rules.WaveBuilder)
local SpawnArea = require(Shared.Rules.SpawnArea)
local HordeSnapshot = require(Shared.Net.HordeSnapshot)
local Units = require(Shared.Util.Units)

local blockout = workspace:WaitForChild("Blockout") :: Model

-- ---------------------------------------------------------------- mapa

local function rectOf(part: BasePart): FlowField.Rect
	local half = part.Size / 2
	return {
		Min = Vector2.new(part.Position.X - half.X, part.Position.Z - half.Z),
		Max = Vector2.new(part.Position.X + half.X, part.Position.Z + half.Z),
	}
end

local ground = blockout:WaitForChild("BLOCKOUT_Suelo") :: BasePart
local gate = blockout:WaitForChild("BLOCKOUT_Porton") :: BasePart
local spawnZone = blockout:WaitForChild("BLOCKOUT_ZonaAparicion") :: BasePart
local floorY = ground.Position.Y + ground.Size.Y / 2

local blocked: { FlowField.Rect } = {}
for _, child in blockout:GetChildren() do
	if child:IsA("BasePart") and child.CanCollide and child ~= ground then
		table.insert(blocked, rectOf(child))
	end
end

local BODY_RADIUS = Units.ToStuds(0.5)
local gateFront = gate.Position.Z + gate.Size.Z / 2 + BODY_RADIUS
local goal: FlowField.Rect = {
	Min = Vector2.new(gate.Position.X - gate.Size.X / 2 + BODY_RADIUS, gateFront),
	Max = Vector2.new(gate.Position.X + gate.Size.X / 2 - BODY_RADIUS, gateFront + 4),
}

local buildStart = os.clock()
local groundRect = rectOf(ground)
local field = FlowField.new({
	Min = groundRect.Min,
	Max = groundRect.Max,
	CellSize = 2,
	Blocked = blocked,
	Goals = { goal },
	Margin = BODY_RADIUS,
})
print(string.format("[Horda] Campo de flujo listo en %.1f ms", (os.clock() - buildStart) * 1000))

-- ---------------------------------------------------------------- tipos de enemigo (una ronda real de la zona 1)

local plan = RoundPlanner.Build({ Mode = "Normal", Zone = "zona_vampiro", Players = 1, Modifiers = {} }, 10)
local mix = WaveBuilder.Interleave(plan.Groups)
local kinds: { string } = {}
local kindIndex: { [string]: number } = {}
for _, id in mix do
	if kindIndex[id] == nil then
		table.insert(kinds, id)
		kindIndex[id] = #kinds
	end
end
ReplicatedStorage:SetAttribute("HordaTipos", HttpService:JSONEncode(kinds))

-- ---------------------------------------------------------------- estado (arreglos paralelos: rápido y sin basura)

local MAX_LIFT = Units.ToStuds(8)
local ATTACK_SECONDS = 3

local ids: { number } = {}
local kindOf: { number } = {}
local posX: { number } = {}
local posZ: { number } = {}
local lift: { number } = {}
local speed: { number } = {}
local attacking: { number } = {} -- segundos atacando (0 = caminando)
local bodies: { EnemyStackRules.StackBody } = {}
local targetLifts: { number } = {}
local alive = 0
local nextId = 1
local nextMix = 1
local gateHits = 0

local function respawn(i: number)
	local center = Vector2.new(spawnZone.Position.X, spawnZone.Position.Z)
	local size = Vector2.new(spawnZone.Size.X - 6, spawnZone.Size.Z - 6)
	local point = SpawnArea.PointIn(center, size, math.random(), math.random())
	posX[i], posZ[i], lift[i], attacking[i] = point.X, point.Y, 0, 0
end

local function add()
	alive += 1
	local i = alive
	local id = mix[nextMix]
	nextMix = nextMix % #mix + 1
	local data = GameData.Enemy(id)
	ids[i] = nextId
	nextId = nextId % 65535 + 1
	kindOf[i] = kindIndex[id]
	speed[i] = Units.ToStuds(data.speed)
	local scale = if data.tier == "Boss" then 2 elseif data.tier == "MiniBoss" then 1.5 else 1
	bodies[i] = {
		Position = Vector2.zero,
		Radius = BODY_RADIUS * scale,
		Height = Units.ToStuds(1.6) * scale,
		Lift = 0,
		Priority = 0,
		CanClimb = not EnemyDefinition.IsBoss(data) and not EnemyDefinition.Flies(data),
		CanSupport = not EnemyDefinition.Flies(data),
	}
	respawn(i)
end

-- ---------------------------------------------------------------- separación (grilla espacial)

local SEPARATION_CELL = 4
local grid: { [number]: { number } } = {}

local function cellKey(x: number, z: number): number
	return math.floor(x / SEPARATION_CELL) * 100000 + math.floor(z / SEPARATION_CELL)
end

local function separation(i: number): (number, number)
	local px, pz = posX[i], posZ[i]
	local cx, cz = math.floor(px / SEPARATION_CELL), math.floor(pz / SEPARATION_CELL)
	local pushX, pushZ = 0, 0
	local minDist = bodies[i].Radius * 2
	for dx = -1, 1 do
		for dz = -1, 1 do
			local bucket = grid[(cx + dx) * 100000 + (cz + dz)]
			if bucket then
				for _, j in bucket do
					if j ~= i then
						local ox, oz = px - posX[j], pz - posZ[j]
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

-- ---------------------------------------------------------------- paso de simulación

local remote = Instance.new("UnreliableRemoteEvent")
remote.Name = "HordaSnapshot"
remote.Parent = ReplicatedStorage

local SEND_INTERVAL = 1 / 15
local sendTimer = 0
local frame = 0
local spawnBudget = 0
local stepTimes: { number } = {}
local reportTimer = 0

local function step(dt: number)
	local target = (workspace:GetAttribute("HordaObjetivo") :: number?) or 150

	-- Aparecen de a poco (20 por segundo) para no dar un tirón al empezar.
	spawnBudget = math.min(spawnBudget + dt * 20, 20)
	while alive < target and spawnBudget >= 1 do
		add()
		spawnBudget -= 1
	end
	while alive > target do
		alive -= 1
	end

	table.clear(grid)
	for i = 1, alive do
		local key = cellKey(posX[i], posZ[i])
		local bucket = grid[key]
		if bucket then
			table.insert(bucket, i)
		else
			grid[key] = { i }
		end
	end

	for i = 1, alive do
		local here = Vector2.new(posX[i], posZ[i])
		if attacking[i] > 0 then
			attacking[i] += dt
			if attacking[i] >= ATTACK_SECONDS then
				respawn(i) -- vuelve a la zona de aparición: la carga se mantiene constante
			end
		elseif field:Distance(here) == 0 then
			attacking[i] = dt
			gateHits += 1
		else
			local dir = field:Direction(here)
			local sx, sz = separation(i)
			local nx = posX[i] + (dir.X * speed[i] + sx * 6) * dt
			local nz = posZ[i] + (dir.Y * speed[i] + sz * 6) * dt
			if field:Distance(Vector2.new(nx, nz)) ~= nil then -- no se mete en obstáculos
				posX[i], posZ[i] = nx, nz
			end
		end
		local body = bodies[i]
		body.Position = Vector2.new(posX[i], posZ[i])
		body.Lift = lift[i]
		body.Priority = field:Distance(body.Position) or 0
	end

	EnemyStackRules.TargetLifts(bodies, 0.8, MAX_LIFT, targetLifts, alive)
	for i = 1, alive do
		lift[i] = EnemyStackRules.Step(lift[i], targetLifts[i], dt, Units.ToStuds(6), Units.ToStuds(10))
	end
end

local function send()
	frame = (frame + 1) % 65536
	local entries: { HordeSnapshot.Entry } = table.create(alive)
	for i = 1, alive do
		entries[i] = { Id = ids[i], Kind = kindOf[i], X = posX[i], Z = posZ[i], Lift = lift[i] }
	end
	for _, packet in HordeSnapshot.Encode(entries, frame) do
		remote:FireAllClients(packet)
	end
end

RunService.Heartbeat:Connect(function(dt: number)
	local start = os.clock()
	debug.profilebegin("Horda")
	step(dt)
	sendTimer += dt
	if sendTimer >= SEND_INTERVAL then
		sendTimer -= SEND_INTERVAL
		send()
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
		workspace:SetAttribute("HordaVivos", alive)
		workspace:SetAttribute("HordaServidorMs", math.round(sum / math.max(1, #stepTimes) * 100) / 100)
		workspace:SetAttribute("HordaServidorMaxMs", math.round(worst * 100) / 100)
		workspace:SetAttribute("HordaGolpesPorton", gateHits)
		workspace:SetAttribute("HordaPasosPorSegundo", #stepTimes / 2)
		table.clear(stepTimes)
	end
end)

print(
	string.format(
		"[Horda] Prototipo activo: suelo en Y=%.1f, %d obstáculos, tipos: %s",
		floorY,
		#blocked,
		table.concat(kinds, ", ")
	)
)
