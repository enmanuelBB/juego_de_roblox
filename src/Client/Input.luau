--!strict
-- Controles del jugador (fase 3) con el Input Action System de Roblox: una acción por cosa que se puede hacer y, en
-- cada una, la tecla, el botón del mando y el botón táctil. Las mismas teclas que Unity (notas/ATAJOS_DE_TECLADO.md):
-- clic izquierdo dispara, R recarga, Q/E/F las habilidades (mando: botón este, cruceta arriba y cruceta abajo), V cambia
-- de cámara. Enter reinicia tras el Game Over (solo en esta fase de prueba).
-- Botones táctiles provisionales, sin diseño; solo se ven cuando la entrada preferida es táctil.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Signal = require(game:GetService("ReplicatedStorage").Packages.Signal)

local Input = {}

export type Action = "Fire" | "Reload" | "Ability1" | "Ability2" | "Ability3" | "ToggleView" | "Restart"

-- Pressed(action)
Input.Pressed = Signal.new()

type Spec = { Name: Action, Keys: { Enum.KeyCode }, Touch: string? }

local SPECS: { Spec } = {
	{ Name = "Fire", Keys = { Enum.KeyCode.MouseLeftButton, Enum.KeyCode.ButtonR2 }, Touch = "Disparar" },
	{ Name = "Reload", Keys = { Enum.KeyCode.R, Enum.KeyCode.ButtonX }, Touch = "Recargar" },
	{ Name = "Ability1", Keys = { Enum.KeyCode.Q, Enum.KeyCode.ButtonB }, Touch = "Q" },
	{ Name = "Ability2", Keys = { Enum.KeyCode.E, Enum.KeyCode.DPadUp }, Touch = "E" },
	{ Name = "Ability3", Keys = { Enum.KeyCode.F, Enum.KeyCode.DPadDown }, Touch = "F" },
	{ Name = "ToggleView", Keys = { Enum.KeyCode.V, Enum.KeyCode.ButtonR3 } },
	{ Name = "Restart", Keys = { Enum.KeyCode.Return, Enum.KeyCode.ButtonStart }, Touch = "Reiniciar" },
}

local touchGui: ScreenGui

local function touchButton(label: string, index: number): TextButton
	local button = Instance.new("TextButton")
	button.Name = label
	button.Text = label
	button.Size = UDim2.fromOffset(84, 56)
	button.AnchorPoint = Vector2.new(1, 1)
	-- columna a la derecha, encima del botón de salto de Roblox
	button.Position = UDim2.new(1, -16, 1, -150 - (index - 1) * 62)
	button.Parent = touchGui
	return button
end

local function showTouch()
	touchGui.Enabled = UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

function Input.Start()
	local player = Players.LocalPlayer
	touchGui = Instance.new("ScreenGui")
	touchGui.Name = "ControlesTactiles"
	touchGui.ResetOnSpawn = false
	touchGui.Parent = player:WaitForChild("PlayerGui")

	local context = Instance.new("InputContext")
	context.Name = "Juego"

	local touchIndex = 0
	for _, spec in SPECS do
		local action = Instance.new("InputAction")
		action.Name = spec.Name
		for _, key in spec.Keys do
			local binding = Instance.new("InputBinding")
			binding.KeyCode = key
			binding.Parent = action
		end
		if spec.Touch then
			touchIndex += 1
			local binding = Instance.new("InputBinding")
			binding.UIButton = touchButton(spec.Touch, touchIndex)
			binding.Parent = action
		end
		action.Pressed:Connect(function()
			if UserInputService:GetFocusedTextBox() == nil then
				Input.Pressed:Fire(spec.Name)
			end
		end)
		action.Parent = context
	end
	context.Parent = player:WaitForChild("PlayerScripts")

	showTouch()
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(showTouch)
end

return Input
