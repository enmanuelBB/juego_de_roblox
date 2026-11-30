--!strict
-- Proyectiles de los enemigos (fase 4, opción 1 del diseño): el servidor los mueve y decide el impacto; a los clientes
-- solo les avisa una vez al lanzar (ProjectileLaunched) y otra al desaparecer (ProjectileGone), y ellos los mueven con
-- la misma cuenta (Client/ProjectileRenderer). Como EnemyProjectile.cs de Unity: línea recta hacia donde estará el
-- objetivo, se pueden esquivar, viven 6 s. Tocan a cualquier jugador de pie (en Unity el único jugador era el
-- objetivo) o, los que van al portón, al portón.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ProjectileMath = require(Shared.Rules.ProjectileMath)
local Remotes = require(Shared.Net.Remotes)
local Units = require(Shared.Util.Units)
local EnemyService = require(script.Parent.EnemyService)
local PlayerLife = require(script.Parent.Parent.Combat.PlayerLife)

local ProjectileService = {}

ProjectileService.MaxAlive = 200 -- tope por rendimiento

type Projectile = {
	Id: number,
	Position: Vector3,
	Velocity: Vector3,
	Radius: number,
	Damage: number,
	ToGate: boolean,
	DiesAt: number,
}

local alive: { [number]: Projectile } = {}
local count = 0
local nextId = 1
local launched: RemoteEvent
local gone: RemoteEvent

local function remove(id: number)
	if alive[id] then
		alive[id] = nil
		count -= 1
		gone:FireAllClients(id)
	end
end

-- Origen, punto apuntado y velocidad del objetivo en studs; velocidad del proyectil y tamaño en metros (datos).
function ProjectileService.Launch(
	origin: Vector3,
	aim: Vector3,
	targetVelocity: Vector3,
	speedMeters: number,
	sizeMeters: number,
	damage: number,
	toGate: boolean,
	isBoss: boolean
)
	if count >= ProjectileService.MaxAlive or damage <= 0 then
		return
	end
	local velocity = ProjectileMath.Launch(origin, aim, targetVelocity, Units.ToStuds(speedMeters))
	if velocity.Magnitude < 1e-3 then
		return
	end
	local id = nextId
	nextId += 1
	local radius = Units.ToStuds(ProjectileMath.HitRadius(sizeMeters))
	alive[id] = {
		Id = id,
		Position = origin,
		Velocity = velocity,
		Radius = radius,
		Damage = damage,
		ToGate = toGate,
		DiesAt = os.clock() + ProjectileMath.Lifetime,
	}
	count += 1
	launched:FireAllClients(id, origin, velocity, radius, isBoss)
end

-- Quita todos (reiniciar la partida).
function ProjectileService.Clear()
	for id in alive do
		remove(id)
	end
end

local function step(dt: number)
	if count == 0 then
		return
	end
	local now = os.clock()
	local players = EnemyService.Players()
	local gateCenter, gateSize = EnemyService.Gate()
	for id, projectile in alive do
		projectile.Position += projectile.Velocity * dt
		local hit = false
		if projectile.ToGate then
			local point = ProjectileMath.ClosestPointOnBox(projectile.Position, gateCenter, gateSize)
			if ProjectileMath.Hits(projectile.Position, projectile.Radius, point) then
				EnemyService.GateHit:Fire(projectile.Damage)
				hit = true
			end
		end
		if not hit then
			for _, target in players do
				-- el jugador como una cápsula vertical de ~5 studs: se mira el punto más cercano de su eje
				local y = math.clamp(projectile.Position.Y, target.Position.Y - 2.5, target.Position.Y + 2)
				local point = Vector3.new(target.Position.X, y, target.Position.Z)
				if ProjectileMath.Hits(projectile.Position, projectile.Radius + 1, point) then
					PlayerLife.Damage(target.Player, projectile.Damage)
					hit = true
					break
				end
			end
		end
		if hit or now >= projectile.DiesAt then
			remove(id)
		end
	end
end

function ProjectileService.Start()
	launched = Remotes.Get("ProjectileLaunched")
	gone = Remotes.Get("ProjectileGone")
	EnemyService.SetLauncher(ProjectileService.Launch)
	RunService.Heartbeat:Connect(step)
end

return ProjectileService
