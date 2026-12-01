--!strict
-- Controles del jugador (fase 3) con el Input Action System de Roblox: una acción por cosa que se puede hacer y, en
-- cada una, la tecla, el botón del mando y el botón táctil. Las mismas teclas que Unity (notas/ATAJOS_DE_TECLADO.md):
-- clic izquierdo dispara, R recarga, Q/E/F las habilidades (mando: botón este, cruceta arriba y cruceta abajo), V cambia
-- de cámara. Enter reinicia tras el Game Over (solo en esta fase de prueba).
-- Fase 5: clic derecho (Aim) para el disparo básico de Frieren y cancelar el campo de flores; C (SwitchCharacter,
-- provisional, sin botón táctil) cambia de personaje; Released(action) e IsHeld(action) para mantener o cargar.
-- Botones táctiles provisionales, sin diseño; solo se ven cuando la entrada preferida es táctil.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Signal = require(game:GetService("ReplicatedStorage").Packages.Signal)

local Input = {}

export type Action =
	"Fire"
	| "Aim"
	| "Reload"
	| "Ability1"
	| "Ability2"
	| "Ability3"
	| "ToggleView"
	| "Restart"
	| "SwitchCharacter"
	| "Upgrades"

-- Pressed(action) y Released(action)
Input.Pressed = Signal.new()
Input.Released = Signal.new()

local held: { [string]: boolean } = {}

type Spec = { Name: Action, Keys: { Enum.KeyCode }, Touch: string? }

local SPECS: { Spec } = {
	{ Name = "Fire", Keys = { Enum.KeyCode.MouseLeftButton, Enum.KeyCode.ButtonR2 }, Touch = "Disparar" },
	{ Name = "Aim", Keys = { Enum.KeyCode.MouseRightButton, Enum.KeyCode.ButtonL2 }, Touch = "Básico" },
	{ Name = "Reload", Keys = { Enum.KeyCode.R, Enum.KeyCode.ButtonX }, Touch = "Recargar" },
	{ Name = "Ability1", Keys = { Enum.KeyCode.Q, Enum.KeyCode.ButtonB }, Touch = "Q" },
	{ Name = "Ability2", Keys = { Enum.KeyCode.E, Enum.KeyCode.DPadUp }, Touch = "E" },
	{ Name = "Ability3", Keys = { Enum.KeyCode.F, Enum.KeyCode.DPadDown }, Touch = "F" },
	{ Name = "ToggleView", Keys = { Enum.KeyCode.V, Enum.KeyCode.ButtonR3 } },
	{ Name = "Restart", Keys = { Enum.KeyCode.Return, Enum.KeyCode.ButtonStart }, Touch = "Reiniciar" },
	{ Name = "SwitchCharacter", Keys = { Enum.KeyCode.C } },
	{ Name = "Upgrades", Keys = { Enum.KeyCode.M, Enum.KeyCode.ButtonSelect } },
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

-- Ctrl (teclado) o L1 (mando) apretados: Q/E/F suben la habilidad en vez de lanzarla (estilo LoL, fase 6).
function Input.IsModifierHeld(): boolean
	return UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)
		or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
		or UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonL1)
end

-- El botón táctil de una acción (para poner encima el "+" de subir habilidad), o nil.
function Input.TouchButton(label: string): GuiButton?
	local button = touchGui and touchGui:FindFirstChild(label)
	return if button and button:IsA("GuiButton") then button else nil
end

-- La acción sigue apretada (mantener el clic repite el golpe de la espada o el disparo básico).
function Input.IsHeld(action: Action): boolean
	return held[action] == true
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
				held[spec.Name] = true
				Input.Pressed:Fire(spec.Name)
			end
		end)
		action.Released:Connect(function()
			if held[spec.Name] then
				held[spec.Name] = nil
				Input.Released:Fire(spec.Name)
			end
		end)
		action.Parent = context
	end
	context.Parent = player:WaitForChild("PlayerScripts")

	showTouch()
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(showTouch)
end

return Input
