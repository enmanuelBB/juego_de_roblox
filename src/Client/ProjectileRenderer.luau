--!strict
-- Dibuja los proyectiles de los enemigos (fase 4, opción 1 del diseño): el servidor avisa una vez al lanzar
-- (ProjectileLaunched: id, origen, velocidad, radio, de jefe) y otra al desaparecer (ProjectileGone: id); aquí cada uno
-- avanza con la misma cuenta que en el servidor. Esfera provisional, sin diseño.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ProjectileMath = require(Shared.Rules.ProjectileMath)
local Remotes = require(Shared.Net.Remotes)

local ProjectileRenderer = {}

type Shot = { Part: BasePart, Velocity: Vector3 }

local shots: { [number]: Shot } = {}

function ProjectileRenderer.Start()
	local folder = Instance.new("Folder")
	folder.Name = "Proyectiles"
	folder.Parent = workspace

	Remotes.Get("ProjectileLaunched").OnClientEvent
		:Connect(function(id: number, origin: Vector3, velocity: Vector3, radius: number, isBoss: boolean)
			local part = Instance.new("Part")
			part.Shape = Enum.PartType.Ball
			part.Size = Vector3.one * math.max(0.4, (radius - 0.35) * 2)
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
			part.Material = Enum.Material.Neon
			part.Color = if isBoss then Color3.fromRGB(255, 90, 25) else Color3.fromRGB(170, 90, 255)
			part.Position = origin
			part.Parent = folder
			Debris:AddItem(part, ProjectileMath.Lifetime + 0.5)
			shots[id] = { Part = part, Velocity = velocity }
		end)

	Remotes.Get("ProjectileGone").OnClientEvent:Connect(function(id: number)
		local shot = shots[id]
		if shot then
			shot.Part:Destroy()
			shots[id] = nil
		end
	end)

	RunService.RenderStepped:Connect(function(dt: number)
		for id, shot in shots do
			if shot.Part.Parent == nil then
				shots[id] = nil
			else
				shot.Part.Position += shot.Velocity * dt
			end
		end
	end)
end

return ProjectileRenderer
