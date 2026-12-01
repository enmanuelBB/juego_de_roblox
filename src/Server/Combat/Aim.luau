--!strict
-- Validación del apunte que manda el cliente, común a los kits (fase 5; sale de PlayerCombat de la fase 3).
-- Opción 1 del diseño de la fase 3: el cliente dice a qué enemigo le dio y el servidor lo revisa (HitValidation +
-- raycast contra el mapa). Para las áreas (fase 5) el cliente manda un punto o una dirección y el servidor lo acota.
-- Las paredes se miran siempre desde la cabeza que conoce el servidor, no desde el origen del cliente.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HitValidation = require(Shared.Rules.HitValidation)
local Units = require(Shared.Util.Units)
local Mathf = require(Shared.Util.Mathf)

local EnemyService = require(script.Parent.Parent.Enemies.EnemyService)

local Aim = {}

Aim.PointMargin = 4 -- studs de margen sobre el alcance de un punto apuntado (retraso de la red)

function Aim.Head(player: Player): BasePart?
	local model = player.Character
	local head = model and model:FindFirstChild("Head")
	return if head and head:IsA("BasePart") then head else nil
end

function Aim.Root(player: Player): BasePart?
	local model = player.Character
	local root = model and model:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

function Aim.Reject(player: Player)
	player:SetAttribute(
		"ImpactosRechazados",
		((player:GetAttribute("ImpactosRechazados") :: number?) or 0) + 1
	)
end

local mapParams = RaycastParams.new()
mapParams.FilterType = Enum.RaycastFilterType.Include
mapParams.IgnoreWater = true

-- La primera pared del mapa (workspace.Blockout) entre los dos puntos, o nil.
function Aim.FirstWall(from: Vector3, to: Vector3): Vector3?
	local blockout = workspace:FindFirstChild("Blockout")
	if blockout == nil then
		return nil
	end
	mapParams.FilterDescendantsInstances = { blockout }
	local hit = workspace:Raycast(from, to - from, mapParams)
	return if hit then hit.Position else nil
end

-- El enemigo que dice el cliente, si el impacto es creíble y no hay una pared entre medio.
function Aim.ValidTarget(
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
	local head = Aim.Head(player)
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
		Aim.Reject(player)
		return nil
	end
	-- Desde la cabeza del servidor: el origen del cliente puede estar hasta HitValidation.MaxOriginOffset studs corrido,
	-- y con eso un tramposo lo pondría al otro lado de una pared delgada.
	local toEnemy = enemy.Position - head.Position
	local stop = head.Position + Mathf.Normalize(toEnemy) * math.max(0, toEnemy.Magnitude - enemy.HitRadius)
	if Aim.FirstWall(head.Position, stop) then
		Aim.Reject(player)
		return nil
	end
	return enemy
end

-- Un punto apuntado (Zoltraak, campo de flores): nil si está más lejos que el alcance (más el margen) desde la cabeza;
-- si hay una pared en medio, el punto de la pared.
function Aim.ValidPoint(player: Player, point: Vector3, rangeMeters: number): Vector3?
	local head = Aim.Head(player)
	if head == nil then
		return nil
	end
	if (point - head.Position).Magnitude > Units.ToStuds(rangeMeters) + Aim.PointMargin then
		Aim.Reject(player)
		return nil
	end
	return Aim.FirstWall(head.Position, point) or point
end

-- Dirección horizontal unitaria (para conos), o la mirada del personaje si la del cliente es vertical o nula.
function Aim.Flat(player: Player, direction: Vector3): Vector3
	local flat = Mathf.Normalize(Mathf.Flat(direction))
	if flat.Magnitude > 0.5 then
		return flat
	end
	local root = Aim.Root(player)
	return if root then Mathf.Normalize(Mathf.Flat(root.CFrame.LookVector)) else Vector3.new(0, 0, 1)
end

return Aim
