--!strict
-- Guts en el cliente (fase 5): pide los golpes y las habilidades con la dirección de la mira y dibuja lo suyo al
-- instante (provisional, sin diseño). El servidor decide a quién le da cada área, la Furia y la invulnerabilidad.
-- La embestida la mueve el cliente (como todo el movimiento): una LinearVelocity horizontal durante dashSeconds.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared.Data.GameData)
local DashRules = require(Shared.Rules.DashRules)
local GutsKit = require(Shared.Rules.GutsKit)
local Remotes = require(Shared.Net.Remotes)
local Units = require(Shared.Util.Units)
local Aim = require(script.Parent.Parent.Aim)
local Input = require(script.Parent.Parent.Input)
local Common = require(script.Parent.Common)

local Guts = {}

local player = Players.LocalPlayer
local sword = GameData.Weapon("Espada")
local flame = GameData.Ability("Llamarada")
local dash = GameData.Ability("Embestida")
local armor = GameData.Ability("Armadura")

local AIM_RANGE = Units.ToStuds(40) -- solo para la dirección de la mira
local SWORD_COLOR = Color3.fromRGB(220, 220, 230)
local FLAME_COLOR = Color3.fromRGB(255, 120, 30)
local SHOT_COLOR = Color3.fromRGB(255, 40, 25)

local nextSwing = 0
local shotConnection: RBXScriptConnection? = nil

local function armorOn(): boolean
	return player:GetAttribute("Armadura") == true
end

local function swing()
	local t = workspace:GetServerTimeNow()
	if not Common.CanAct() or t < nextSwing then
		return
	end
	local root = Aim.Root()
	if root == nil then
		return
	end
	local cadence = if armorOn() then armor.cadenceMultiplier else 1
	nextSwing = t + GutsKit.SwingInterval(sword, 0, cadence)
	local from, direction = Aim.Direction(AIM_RANGE)
	local arc = GutsKit.SwingArc(sword, if armorOn() then armor.swingArcDegrees else nil)
	Aim.Wedge(root.Position, direction, Units.ToStuds(sword.range), arc, SWORD_COLOR)
	Remotes.Get("Fire"):FireServer(from, direction, nil)
end

local function flameBurst()
	local root = Aim.Root()
	if root == nil then
		return
	end
	local from, direction = Aim.Direction(AIM_RANGE)
	Aim.Wedge(root.Position, direction, Units.ToStuds(flame.range), flame.coneDegrees, FLAME_COLOR)
	Remotes.Get("CastAbility"):FireServer(1, from, direction)
end

-- Empuja a Guts `dashDistance` en `dashSeconds` (solo en horizontal: la gravedad sigue igual).
local function dashMove()
	local root = Aim.Root()
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if root == nil or humanoid == nil then
		return
	end
	local from, aim = Aim.Direction(AIM_RANGE)
	local direction = DashRules.Direction(humanoid.MoveDirection, aim)
	if direction.Magnitude < 0.5 then
		direction = DashRules.Direction(Vector3.zero, root.CFrame.LookVector)
	end
	Remotes.Get("CastAbility"):FireServer(2, from, direction)

	local attachment = Instance.new("Attachment")
	attachment.Parent = root
	local push = Instance.new("LinearVelocity")
	push.Attachment0 = attachment
	push.RelativeTo = Enum.ActuatorRelativeTo.World
	push.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	push.MaxAxesForce = Vector3.new(1e6, 0, 1e6)
	push.VectorVelocity = direction * Units.ToStuds(dash.dashDistance) / dash.dashSeconds
	push.Parent = root
	Debris:AddItem(push, dash.dashSeconds)
	Debris:AddItem(attachment, dash.dashSeconds)
end

-- El disparo de la salva: el servidor publica dónde pegó (DisparoEmbestida).
local function drawShot()
	local point = player:GetAttribute("DisparoEmbestida")
	local root = Aim.Root()
	if typeof(point) == "Vector3" and root then
		Aim.Tracer(root.Position, point, 0.35, SHOT_COLOR, 0.18)
	end
end

function Guts.Start()
	shotConnection = player:GetAttributeChangedSignal("DisparoEmbestida"):Connect(drawShot)
end

function Guts.Stop()
	if shotConnection then
		shotConnection:Disconnect()
		shotConnection = nil
	end
end

function Guts.OnPressed(action: string)
	if action == "Fire" then
		swing()
	elseif not Common.CanAct() then
		return
	elseif action == "Ability1" then
		if Common.Ready(1) then
			flameBurst()
		end
	elseif action == "Ability2" then
		if Common.Ready(2) then
			dashMove()
		end
	elseif action == "Ability3" then
		if armorOn() or Common.Ready(3) then -- puesta, la tecla la apaga aunque haya enfriamiento
			Remotes.Get("CastAbility"):FireServer(3)
		end
	end
end

function Guts.OnReleased(_action: string) end

-- Mantener el clic repite el golpe al ritmo de la espada.
function Guts.Step(_dt: number)
	if Input.IsHeld("Fire") then
		swing()
	end
end

return Guts
