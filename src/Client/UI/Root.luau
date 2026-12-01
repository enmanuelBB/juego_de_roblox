--!strict
-- Raíz de la UI (fase 6): un solo ScreenGui con la zona segura del celular y un UIScale según el alto de la pantalla,
-- y la pila de menús abiertos. Con un menú abierto el ratón se suelta (CameraController) y el juego no recibe la
-- entrada (Combat). B en el mando cierra el de arriba; cada menú tiene además su botón para cerrar.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Signal = require(ReplicatedStorage.Packages.Signal)

local Root = {}

-- MenuChanged(): se abrió o se cerró un menú.
Root.MenuChanged = Signal.new()

type Entry = { Name: string, Close: () -> () }

local stack: { Entry } = {}
local gui: ScreenGui? = nil
local scale: UIScale? = nil

local function refreshScale()
	local camera = workspace.CurrentCamera
	if scale and camera then
		scale.Scale = math.clamp(camera.ViewportSize.Y / 1080, 0.6, 1.2)
	end
end

function Root.Gui(): ScreenGui
	if gui then
		return gui
	end
	local created = Instance.new("ScreenGui")
	created.Name = "Interfaz"
	created.ResetOnSpawn = false
	created.IgnoreGuiInset = false
	created.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	created.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local uiScale = Instance.new("UIScale")
	uiScale.Parent = created
	scale = uiScale
	created.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui = created
	refreshScale()
	return created
end

function Root.AnyMenuOpen(): boolean
	return #stack > 0
end

function Root.IsOpen(name: string): boolean
	for _, entry in stack do
		if entry.Name == name then
			return true
		end
	end
	return false
end

-- Anota un menú abierto. `close` lo cierra (lo llama B); `first` recibe la selección del mando.
function Root.OpenMenu(name: string, close: () -> (), first: GuiObject?)
	if Root.IsOpen(name) then
		return
	end
	table.insert(stack, { Name = name, Close = close })
	if first and UserInputService.GamepadEnabled then
		GuiService.SelectedObject = first
	end
	Root.MenuChanged:Fire()
end

-- Saca un menú de la pila (lo llama el menú al cerrarse).
function Root.CloseMenu(name: string)
	for i = #stack, 1, -1 do
		if stack[i].Name == name then
			table.remove(stack, i)
			if #stack == 0 then
				GuiService.SelectedObject = nil
			end
			Root.MenuChanged:Fire()
			return
		end
	end
end

function Root.Start()
	Root.Gui()
	local camera = workspace.CurrentCamera
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(refreshScale)
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(refreshScale)
		refreshScale()
	end)
	UserInputService.InputBegan:Connect(function(input: InputObject)
		if input.KeyCode == Enum.KeyCode.ButtonB and #stack > 0 then
			stack[#stack].Close()
		end
	end)
end

return Root
