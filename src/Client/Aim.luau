--!strict
-- La mira del cliente y el dibujo provisional de los ataques, común a los kits (fase 5; sale de Combat.luau de la
-- fase 3). El cliente apunta contra lo que ve (el mapa y los enemigos tal como los dibuja HordeRenderer).
-- Se manda como origen la cabeza del personaje: en tercera persona la cámara queda lejos de ella, y las paredes se
-- miran desde la cabeza, igual que en el servidor. Todo lo que se dibuja aquí es provisional, sin diseño.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RaySphere = require(Shared.Rules.RaySphere)
local HitValidation = require(Shared.Rules.HitValidation)
local Mathf = require(Shared.Util.Mathf)
local HordeRenderer = require(script.Parent.HordeRenderer)
local CameraController = require(script.Parent.CameraController)

local Aim = {}

local player = Players.LocalPlayer

local mapParams = RaycastParams.new()
mapParams.FilterType = Enum.RaycastFilterType.Exclude
mapParams.IgnoreWater = true

local function refreshExclude()
	local exclude: { Instance } = {}
	if player.Character then
		table.insert(exclude, player.Character)
	end
	for _, name in { "Horda", "Almas", "Efectos", "EfectosLocales" } do
		local folder = workspace:FindFirstChild(name)
		if folder then
			table.insert(exclude, folder)
		end
	end
	mapParams.FilterDescendantsInstances = exclude
end

function Aim.Head(): BasePart?
	local character = player.Character
	local part = character and character:FindFirstChild("Head")
	return if part and part:IsA("BasePart") then part else nil
end

function Aim.Root(): BasePart?
	local character = player.Character
	local part = character and character:FindFirstChild("HumanoidRootPart")
	return if part and part:IsA("BasePart") then part else nil
end

-- De dónde sale la línea que se dibuja: en primera persona un poco más abajo, para que se vea.
function Aim.ShotFrom(): Vector3?
	local h = Aim.Head()
	if h == nil then
		return nil
	end
	return if CameraController.IsFirstPerson() then h.Position - Vector3.new(0, 0.6, 0) else h.Position
end

local function centerRay(): Ray
	local camera = workspace.CurrentCamera
	local viewport = camera.ViewportSize
	return camera:ViewportPointToRay(viewport.X / 2, viewport.Y / 2)
end

-- Lo que hay en la mira: el punto apuntado y el enemigo (o nil), hasta `rangeStuds`.
function Aim.Target(rangeStuds: number): (Vector3, number?)
	refreshExclude()
	local ray = centerRay()
	-- En tercera persona la cámara queda detrás del personaje: el rayo empieza a la altura de la cabeza, para no darle
	-- a lo que hay entre la cámara y el personaje (eso quedaría detrás de él).
	local h = Aim.Head()
	local start = ray.Origin
		+ ray.Direction
			* (if h then HitValidation.AimStartDistance(ray.Origin, ray.Direction, h.Position) else 0)
	local best = rangeStuds
	local point = start + ray.Direction * rangeStuds
	local wall = workspace:Raycast(start, ray.Direction * rangeStuds, mapParams)
	if wall then
		best = wall.Distance
		point = wall.Position
	end
	local enemyId: number? = nil
	for id, target in HordeRenderer.Visible() do
		local distance = RaySphere.Cast(start, ray.Direction, target.Position, target.Radius)
		if distance and distance < best then
			best = distance
			point = start + ray.Direction * distance
			enemyId = id
		end
	end
	return point, enemyId
end

-- El punto del suelo apuntado (como AimGroundPoint de Unity): lo primero que toca la mira (o el final del alcance),
-- bajado hasta el piso. Sin piso debajo, a la altura de los pies.
function Aim.GroundPoint(rangeStuds: number): Vector3
	local point = Aim.Target(rangeStuds)
	local ground = workspace:Raycast(point + Vector3.new(0, 50, 0), Vector3.new(0, -200, 0), mapParams)
	if ground then
		return ground.Position
	end
	local root = Aim.Root()
	return Vector3.new(point.X, if root then root.Position.Y - 3 else point.Y, point.Z)
end

-- Dirección de la mira (cabeza → punto apuntado), para conos y rayos.
function Aim.Direction(rangeStuds: number): (Vector3, Vector3)
	local h = Aim.Head()
	local point = Aim.Target(rangeStuds)
	local from = if h then h.Position else point
	return from, point - from
end

-- ---------------------------------------------------------------- dibujo provisional

local function localFolder(): Instance
	local folder = workspace:FindFirstChild("EfectosLocales")
	if folder == nil then
		folder = Instance.new("Folder")
		folder.Name = "EfectosLocales"
		folder.Parent = workspace
	end
	return folder :: Instance
end

local function part(color: Color3, transparency: number): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = transparency
	return p
end

function Aim.Tracer(from: Vector3, to: Vector3, width: number, color: Color3, seconds: number?)
	local length = (to - from).Magnitude
	if length < 0.1 then
		return
	end
	local line = part(color, 0)
	line.Size = Vector3.new(width, width, length)
	line.CFrame = CFrame.lookAt((from + to) / 2, to)
	line.Parent = localFolder()
	Debris:AddItem(line, seconds or 0.08)
end

-- Una cuña horizontal de piezas finas (cono de la espada o de la llamarada).
function Aim.Wedge(origin: Vector3, forward: Vector3, range: number, arcDegrees: number, color: Color3)
	local flat = Mathf.Normalize(Mathf.Flat(forward))
	if flat.Magnitude < 0.5 then
		return
	end
	local rays = math.max(3, math.floor(arcDegrees / 15))
	for i = 0, rays do
		local angle = math.rad(-arcDegrees / 2 + arcDegrees * i / rays)
		local dir = CFrame.Angles(0, angle, 0):VectorToWorldSpace(flat)
		Aim.Tracer(origin, origin + dir * range, 0.15, color, 0.15)
	end
end

function Aim.Sphere(center: Vector3, radius: number, color: Color3, seconds: number?)
	local ball = part(color, 0.5)
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.one * radius * 2
	ball.CFrame = CFrame.new(center)
	ball.Parent = localFolder()
	Debris:AddItem(ball, seconds or 0.3)
end

-- Un anillo plano en el suelo (colocar el campo de flores). Devuelve la pieza para moverla.
function Aim.Ring(radius: number, color: Color3): Part
	local ring = part(color, 0.6)
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.2, radius * 2, radius * 2)
	ring.Parent = localFolder()
	return ring
end

function Aim.PlaceRing(ring: Part, center: Vector3)
	ring.CFrame = CFrame.new(center + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90))
end

return Aim
