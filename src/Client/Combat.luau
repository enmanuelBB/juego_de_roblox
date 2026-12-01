--!strict
-- Combate del lado del cliente: elige el kit del personaje que publica el servidor (atributo Personaje) y le pasa la
-- entrada (fase 5; en la fase 3 aquí vivía todo Alucard, que ahora está en Kits/Alucard). Lo común se queda aquí:
-- cambiar de cámara, reiniciar tras el Game Over y la tecla C provisional para cambiar de personaje.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared").Net.Remotes)
local Input = require(script.Parent.Input)
local CameraController = require(script.Parent.CameraController)
local KitCommon = require(script.Parent.Kits.Common)
local Root = require(script.Parent.UI.Root)

local Combat = {}

-- En el orden en que los recorre la tecla C (el servidor ignora los que el jugador no tiene).
local ORDER = { "alucard", "guts", "maga" }

local KITS: { [string]: KitCommon.ClientKit } = {
	alucard = require(script.Parent.Kits.Alucard),
	guts = require(script.Parent.Kits.Guts),
	maga = require(script.Parent.Kits.Frieren),
}

local SLOTS: { [string]: number } = { Ability1 = 1, Ability2 = 2, Ability3 = 3 }

local player = Players.LocalPlayer
local current: KitCommon.ClientKit? = nil

local function refresh()
	local id = player:GetAttribute("Personaje")
	local kit = if type(id) == "string" then KITS[id] else nil
	if kit == current then
		return
	end
	if current then
		current.Stop()
	end
	current = kit
	if kit then
		kit.Start()
	end
end

local function nextCharacter(): string
	local id = player:GetAttribute("Personaje")
	for i, candidate in ORDER do
		if candidate == id then
			return ORDER[i % #ORDER + 1]
		end
	end
	return ORDER[1]
end

function Combat.Start()
	Input.Pressed:Connect(function(action: string)
		if action == "ToggleView" then
			CameraController.Toggle()
		elseif action == "Restart" then
			-- Enter: votar para empezar, "Listo" en la pausa o reiniciar tras el Game Over (fase 6).
			local phase = workspace:GetAttribute("Fase")
			if phase == "Fin" then
				Remotes.Get("Restart"):FireServer()
			elseif phase == "Espera" then
				Remotes.Get("VoteStart"):FireServer()
			elseif phase == "Pausa" then
				Remotes.Get("VoteReady"):FireServer()
			end
		elseif SLOTS[action] and Input.IsModifierHeld() then
			-- Ctrl+Q/E/F (o L1 + botón): subir la habilidad con un punto de nivel, sin lanzarla (estilo LoL).
			Remotes.Get("SpendAbilityPoint"):FireServer(SLOTS[action])
		elseif action == "SwitchCharacter" then
			Remotes.Get("SelectCharacter"):FireServer(nextCharacter())
		elseif current and not Root.AnyMenuOpen() then -- con un menú abierto, el clic es para el menú
			current.OnPressed(action)
		end
	end)
	Input.Released:Connect(function(action: string)
		if current then
			current.OnReleased(action)
		end
	end)
	-- Al abrir un menú se corta lo que se estaba haciendo (cargar el Zoltraak, colocar el campo).
	Root.MenuChanged:Connect(function()
		if current and Root.AnyMenuOpen() then
			current.Stop()
			current.Start()
		end
	end)
	player:GetAttributeChangedSignal("Personaje"):Connect(refresh)
	refresh()
	RunService.RenderStepped:Connect(function(dt: number)
		if current and not Root.AnyMenuOpen() then
			current.Step(dt)
		end
	end)
end

return Combat
