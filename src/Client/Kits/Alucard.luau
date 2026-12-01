--!strict
-- Alucard en el cliente (fase 3, movido aquí en la fase 5 sin cambios): dibuja la bala al instante y le dice al
-- servidor a qué enemigo le dio (opción 1 del diseño); el servidor es el dueño de la munición y los enfriamientos.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared.Data.GameData)
local WeaponDefinition = require(Shared.Data.WeaponDefinition)
local Remotes = require(Shared.Net.Remotes)
local Units = require(Shared.Util.Units)
local Aim = require(script.Parent.Parent.Aim)
local Common = require(script.Parent.Common)

local Alucard = {}

local player = Players.LocalPlayer
local weapon = GameData.Weapon("Pistola")
local heavy = GameData.Ability("DisparoPesado")
local fireInterval = WeaponDefinition.FireRateAt(weapon, 0)
local nextFire = 0

local function canAct(): boolean
	return Common.CanAct() and player:GetAttribute("Niebla") ~= true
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
	local h, from = Aim.Head(), Aim.ShotFrom()
	if h == nil or from == nil then
		return
	end
	nextFire = t + fireInterval
	local point, enemyId = Aim.Target(Units.ToStuds(weapon.range))
	Aim.Tracer(from, point, 0.08, Color3.fromRGB(255, 230, 150))
	Remotes.Get("Fire"):FireServer(h.Position, point - h.Position, enemyId)
end

local function heavyShot()
	local h, from = Aim.Head(), Aim.ShotFrom()
	if h == nil or from == nil or not canAct() then
		return
	end
	local point, enemyId = Aim.Target(Units.ToStuds(heavy.range))
	Aim.Tracer(from, point, 0.25, Color3.fromRGB(200, 30, 30))
	Remotes.Get("CastAbility"):FireServer(1, h.Position, point - h.Position, enemyId)
end

function Alucard.Start() end

function Alucard.Stop() end

function Alucard.OnPressed(action: string)
	if action == "Fire" then
		fire()
	elseif action == "Reload" then
		Remotes.Get("Reload"):FireServer()
	elseif action == "Ability1" then
		if Common.Ready(1) then
			heavyShot()
		end
	elseif action == "Ability2" or action == "Ability3" then
		local slot = if action == "Ability2" then 2 else 3
		if Common.Ready(slot) and canAct() then
			Remotes.Get("CastAbility"):FireServer(slot)
		end
	end
end

function Alucard.OnReleased(_action: string) end

function Alucard.Step(_dt: number) end

return Alucard
