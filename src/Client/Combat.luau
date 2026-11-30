--!strict
-- Disparo y habilidades del lado del cliente (fase 3). El cliente apunta contra lo que ve (el mapa y los enemigos tal
-- como los dibuja HordeRenderer), dibuja la bala al instante y le dice al servidor a qué enemigo le dio; el servidor lo
-- revisa (opción 1 del diseño) y es el dueño de la munición y los enfriamientos (atributos del jugador).
-- Se manda como origen la cabeza del personaje y como dirección (punto apuntado − cabeza): en tercera persona la
-- cámara queda lejos de la cabeza, y las paredes se miran desde la cabeza, igual que en el servidor.
-- La bala es una línea provisional, sin diseño.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared.Data.GameData)
local WeaponDefinition = require(Shared.Data.WeaponDefinition)
local RaySphere = require(Shared.Rules.RaySphere)
local Remotes = require(Shared.Net.Remotes)
local Units = require(Shared.Util.Units)
local HitValidation = require(Shared.Rules.HitValidation)
local HordeRenderer = require(script.Parent.HordeRenderer)
local Input = require(script.Parent.Input)
local CameraController = require(script.Parent.CameraController)

local Combat = {}

local player = Players.LocalPlayer
local weapon = GameData.Weapon("Pistola")
local heavy = GameData.Ability("DisparoPesado")
local fireInterval = WeaponDefinition.FireRateAt(weapon, 0)
local nextFire = 0

local mapParams = RaycastParams.new()
mapParams.FilterType = Enum.RaycastFilterType.Exclude
mapParams.IgnoreWater = true

local function head(): BasePart?
	local character = player.Character
	local part = character and character:FindFirstChild("Head")
	return if part and part:IsA("BasePart") then part else nil
end

-- Lo que hay en la mira: el punto apuntado y el enemigo (o nil), hasta `rangeStuds`.
local function aim(rangeStuds: number): (Vector3, number?)
	local camera = workspace.CurrentCamera
	local viewport = camera.ViewportSize
	local ray = camera:ViewportPointToRay(viewport.X / 2, viewport.Y / 2)
	local exclude: { Instance } = {}
	if player.Character then
		table.insert(exclude, player.Character)
	end
	local horde = workspace:FindFirstChild("Horda")
	if horde then
		table.insert(exclude, horde)
	end
	mapParams.FilterDescendantsInstances = exclude

	-- En tercera persona la cámara queda detrás del personaje: el rayo empieza a la altura de la cabeza, para no darle
	-- a lo que hay entre la cámara y el personaje (eso quedaría detrás de él).
	local h = head()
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

local function tracer(from: Vector3, to: Vector3, width: number, color: Color3)
	local length = (to - from).Magnitude
	if length < 0.1 then
		return
	end
	local line = Instance.new("Part")
	line.Anchored = true
	line.CanCollide = false
	line.CanQuery = false
	line.CanTouch = false
	line.CastShadow = false
	line.Material = Enum.Material.Neon
	line.Color = color
	line.Size = Vector3.new(width, width, length)
	line.CFrame = CFrame.lookAt((from + to) / 2, to)
	line.Parent = workspace
	Debris:AddItem(line, 0.08)
end

local function shotFrom(): Vector3?
	local h = head()
	if h == nil then
		return nil
	end
	-- En primera persona la línea sale un poco abajo para que se vea.
	return if CameraController.IsFirstPerson() then h.Position - Vector3.new(0, 0.6, 0) else h.Position
end

local function canAct(): boolean
	return player:GetAttribute("Caido") ~= true and player:GetAttribute("Niebla") ~= true
end

local function fire()
	if not canAct() or player:GetAttribute("Recargando") == true then
		return
	end
	local t = workspace:GetServerTimeNow()
	if t < nextFire then
		return
	end
	local ammo = ((player:GetAttribute("Municion1") :: number?) or 0)
		+ ((player:GetAttribute("Municion2") :: number?) or 0)
	if ammo <= 0 then
		Remotes.Get("Reload"):FireServer() -- como en Unity: disparar vacío recarga
		return
	end
	local h, from = head(), shotFrom()
	if h == nil or from == nil then
		return
	end
	nextFire = t + fireInterval
	local point, enemyId = aim(Units.ToStuds(weapon.range))
	tracer(from, point, 0.08, Color3.fromRGB(255, 230, 150))
	Remotes.Get("Fire"):FireServer(h.Position, point - h.Position, enemyId)
end

local function heavyShot()
	local h, from = head(), shotFrom()
	if h == nil or from == nil or not canAct() then
		return
	end
	local point, enemyId = aim(Units.ToStuds(heavy.range))
	tracer(from, point, 0.25, Color3.fromRGB(200, 30, 30))
	Remotes.Get("CastAbility"):FireServer(1, h.Position, point - h.Position, enemyId)
end

local function readyAt(slot: number): number
	return (player:GetAttribute(`ListoEn{slot}`) :: number?) or 0
end

local function cast(slot: number)
	local rank = (player:GetAttribute(`Rango{slot}`) :: number?) or 0
	if rank < 1 or workspace:GetServerTimeNow() < readyAt(slot) then
		return
	end
	if slot == 1 then
		heavyShot()
	elseif canAct() then
		Remotes.Get("CastAbility"):FireServer(slot)
	end
end

function Combat.Start()
	Input.Pressed:Connect(function(action: string)
		if action == "Fire" then
			fire()
		elseif action == "Reload" then
			Remotes.Get("Reload"):FireServer()
		elseif action == "Ability1" then
			cast(1)
		elseif action == "Ability2" then
			cast(2)
		elseif action == "Ability3" then
			cast(3)
		elseif action == "ToggleView" then
			CameraController.Toggle()
		elseif action == "Restart" then
			if workspace:GetAttribute("GameOver") == true then
				Remotes.Get("Restart"):FireServer()
			end
		end
	end)
end

return Combat
