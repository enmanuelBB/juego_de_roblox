--!strict
-- Frieren en el cliente (fase 5): clic derecho dispara el rayo básico (mantener repite), clic izquierdo carga el
-- Zoltraak (al soltar cae en el punto del suelo apuntado), Q el rayo de maná, E coloca el campo de flores en dos pasos
-- (E abre el círculo; clic izquierdo o E confirman; clic derecho cancela) y F el pulso. El servidor mide la carga,
-- cobra el maná y decide a quién le da cada área; aquí solo se pide y se dibuja (provisional, sin diseño).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared.Data.GameData)
local WeaponDefinition = require(Shared.Data.WeaponDefinition)
local FlowerFieldRules = require(Shared.Rules.FlowerFieldRules)
local FrierenKit = require(Shared.Rules.FrierenKit)
local Remotes = require(Shared.Net.Remotes)
local Units = require(Shared.Util.Units)
local Aim = require(script.Parent.Parent.Aim)
local Input = require(script.Parent.Parent.Input)
local Common = require(script.Parent.Common)

local Frieren = {}

local player = Players.LocalPlayer
local staff = GameData.Weapon("Baston")
local beamAbility = GameData.Ability("RayoMana")
local field = GameData.Ability("CampoFlores")

local BOLT_COLOR = Color3.fromRGB(150, 215, 255)
local ZOLTRAAK_COLOR = Color3.fromRGB(80, 235, 230)
local BEAM_COLOR = Color3.fromRGB(190, 235, 255)
local FIELD_COLOR = Color3.fromRGB(255, 160, 210)

local nextBasic = 0
local chargingSince: number? = nil
local ring: Part? = nil

local function mana(): number
	return (player:GetAttribute("Mana") :: number?) or 0
end

local function pulseOn(): boolean
	return player:GetAttribute("Pulso") == true
end

-- ---------------------------------------------------------------- disparo básico

local function basic()
	local t = workspace:GetServerTimeNow()
	if not Common.CanAct() or chargingSince ~= nil or ring ~= nil or t < nextBasic then
		return
	end
	local h, from = Aim.Head(), Aim.ShotFrom()
	if h == nil or from == nil then
		return
	end
	nextBasic = t + WeaponDefinition.FireRateAt(staff, 0)
	local point, enemyId = Aim.Target(Units.ToStuds(staff.range))
	Aim.Tracer(from, point, 0.06, BOLT_COLOR)
	Remotes.Get("Fire"):FireServer(h.Position, point - h.Position, enemyId)
end

-- ---------------------------------------------------------------- Zoltraak

local function zoltraakPoint(): Vector3
	return Aim.GroundPoint(Units.ToStuds(staff.zoltraakRange))
end

local function releaseZoltraak(fraction: number)
	local from, direction = Aim.Direction(Units.ToStuds(staff.zoltraakRange))
	local point = zoltraakPoint()
	local shotFrom = Aim.ShotFrom()
	if shotFrom then
		Aim.Tracer(shotFrom, point, 0.2 + 0.4 * fraction, ZOLTRAAK_COLOR, 0.15)
	end
	Aim.Sphere(point, Units.ToStuds(FrierenKit.Zoltraak(staff, fraction).Radius), ZOLTRAAK_COLOR, 0.5)
	Remotes.Get("Charge"):FireServer("release", from, direction, point)
end

local function cancelCharge()
	if chargingSince ~= nil then
		chargingSince = nil
		Remotes.Get("Charge"):FireServer("cancel")
	end
end

local function pressZoltraak()
	if not Common.CanAct() then
		return
	end
	if pulseOn() then
		releaseZoltraak(1) -- con el pulso: uno por clic, sin carga
		return
	end
	if chargingSince == nil and mana() >= staff.zoltraakManaCost then
		chargingSince = os.clock()
		Remotes.Get("Charge"):FireServer("begin")
	end
end

local function releaseCharge()
	local since = chargingSince
	if since == nil then
		return
	end
	chargingSince = nil
	if not Common.CanAct() then
		Remotes.Get("Charge"):FireServer("cancel")
		return
	end
	releaseZoltraak(FrierenKit.ChargeFraction(staff.zoltraakChargeSeconds, os.clock() - since))
end

-- ---------------------------------------------------------------- campo de flores

local function placementPoint(): Vector3
	local root = Aim.Root()
	local point = Aim.GroundPoint(Units.ToStuds(field.fieldPlaceRange + 20))
	return if root
		then FlowerFieldRules.ClampPoint(root.Position, point, Units.ToStuds(field.fieldPlaceRange))
		else point
end

local function closeRing()
	if ring then
		ring:Destroy()
		ring = nil
	end
end

local function openRing()
	if ring == nil and Common.Ready(2) and mana() >= field.manaCost then
		cancelCharge()
		ring = Aim.Ring(Units.ToStuds(field.radius), FIELD_COLOR)
	end
end

local function confirmRing()
	if ring == nil then
		return
	end
	local point = placementPoint()
	closeRing()
	local from, direction = Aim.Direction(Units.ToStuds(field.fieldPlaceRange))
	Remotes.Get("CastAbility"):FireServer(2, from, direction, point)
end

-- ---------------------------------------------------------------- rayo y pulso

local function manaBeam()
	if mana() < staff.abilityManaCost then
		return
	end
	local from, direction = Aim.Direction(Units.ToStuds(staff.abilityRange))
	Remotes.Get("CastAbility"):FireServer(1, from, direction)
	-- La línea sale cuando termina el gesto, como en el servidor.
	task.delay(beamAbility.castSeconds, function()
		local start = Aim.ShotFrom()
		if start then
			local point = Aim.Target(Units.ToStuds(staff.abilityRange))
			Aim.Tracer(start, point, Units.ToStuds(staff.abilityBeamRadius) * 1.5, BEAM_COLOR, 0.25)
		end
	end)
end

-- ---------------------------------------------------------------- entrada

function Frieren.Start() end

function Frieren.Stop()
	closeRing()
	cancelCharge()
end

function Frieren.OnPressed(action: string)
	if action == "Fire" then
		if ring then
			confirmRing()
		else
			pressZoltraak()
		end
	elseif action == "Aim" then
		if ring then
			closeRing()
		else
			basic()
		end
	elseif not Common.CanAct() then
		return
	elseif action == "Ability1" then
		if Common.Ready(1) then
			manaBeam()
		end
	elseif action == "Ability2" then
		if ring then
			confirmRing()
		else
			openRing()
		end
	elseif action == "Ability3" then
		if Common.Ready(3) then
			Remotes.Get("CastAbility"):FireServer(3)
		end
	end
end

function Frieren.OnReleased(action: string)
	if action == "Fire" then
		releaseCharge()
	end
end

function Frieren.Step(_dt: number)
	if not Common.CanAct() then
		closeRing()
		cancelCharge()
		return
	end
	if ring then
		Aim.PlaceRing(ring, placementPoint())
	elseif Input.IsHeld("Aim") then
		basic()
	end
end

return Frieren
