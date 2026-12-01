--!strict
-- Un solo lugar para los RemoteEvents del juego (carpeta ReplicatedStorage.Remotes). El servidor los crea la primera
-- vez que se piden; el cliente espera a que existan. Fase 3: disparo, recarga, habilidades y reiniciar la partida.
-- Lo que pide el cliente nunca se cree a ciegas: el servidor valida tipos (RateLimiter.IsFiniteVector, IsSlot,
-- IsEnemyId), el tope de peticiones y las reglas del juego.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = {}

export type Name =
	"Fire"
	| "Reload"
	| "CastAbility"
	| "Restart"
	| "ProjectileLaunched"
	| "ProjectileGone"
	| "Charge"
	| "SelectCharacter"
	| "BuyUpgrade"
	| "VoteStart"
	| "VoteReady"
	| "SpendAbilityPoint"

local FOLDER = "Remotes"

local function folder(): Instance
	if RunService:IsServer() then
		local existing = ReplicatedStorage:FindFirstChild(FOLDER)
		if existing then
			return existing
		end
		local created = Instance.new("Folder")
		created.Name = FOLDER
		created.Parent = ReplicatedStorage
		return created
	end
	return ReplicatedStorage:WaitForChild(FOLDER)
end

local function get(name: string, className: string): Instance
	local parent = folder()
	if RunService:IsServer() then
		local existing = parent:FindFirstChild(name)
		if existing then
			return existing
		end
		local created = Instance.new(className)
		created.Name = name
		created.Parent = parent
		return created
	end
	return parent:WaitForChild(name)
end

-- Fire(origin: Vector3, direction: Vector3, enemyId: number?)
-- Reload()
-- CastAbility(slot: number, origin: Vector3?, direction: Vector3?, target: number | Vector3 | nil)
--   target: el enemigo apuntado (Disparo pesado) o un punto (campo de flores al confirmar).
-- Charge(phase: "begin" | "release" | "cancel", origin: Vector3?, direction: Vector3?, point: Vector3?) (Zoltraak)
-- SelectCharacter(id: string) (tecla C, provisional hasta la pantalla de selección)
-- BuyUpgrade(kind: "FireRate" | "Reload" | "Damage" | "Bleed") (mejoras de arma, solo en la pausa, fase 6)
-- VoteStart() y VoteReady(): votar (o quitar el voto) para empezar la partida y para saltar la pausa (fase 6)
-- SpendAbilityPoint(target: 1 | 2 | 3 | "bleed"): subir Q, E, F o el sangrado con un punto de nivel de partida
-- Restart()
-- Servidor → clientes (fase 4): ProjectileLaunched(id, origen, velocidad, radio, esJefe) y ProjectileGone(id),
-- todo en studs.
function Remotes.Get(name: Name): RemoteEvent
	return get(name, "RemoteEvent") :: RemoteEvent
end

-- Posiciones de la horda (servidor → clientes), empaquetadas con HordeSnapshot.
function Remotes.HordeSnapshot(): UnreliableRemoteEvent
	return get("HordaSnapshot", "UnreliableRemoteEvent") :: UnreliableRemoteEvent
end

return Remotes
