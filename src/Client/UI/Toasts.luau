--!strict
-- Avisos breves arriba al centro (fase 6, proyecto 2): al subir el nivel de partida ("¡Nivel 4! +1 punto") y el nivel
-- permanente del personaje ("Guts sube al nivel 7 · +8 puntos de árbol"). No avisa del primer valor que llega.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local GameData = require(ReplicatedStorage:WaitForChild("Shared").Data.GameData)
local RunLevel = require(ReplicatedStorage.Shared.Rules.RunLevel)
local Theme = require(script.Parent.Theme)
local Root = require(script.Parent.Root)

local Toasts = {}

local SHOW_SECONDS = 2.5

local list: Frame

function Toasts.Show(text: string, color: Color3?)
	local label = Instance.new("TextLabel")
	label.BackgroundColor3 = Theme.Panel
	label.BackgroundTransparency = 0.15
	label.AutomaticSize = Enum.AutomaticSize.XY
	label.FontFace = Theme.FontBold
	label.TextSize = 30
	label.TextColor3 = color or Theme.Gold
	label.Text = text
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 16)
	padding.PaddingRight = UDim.new(0, 16)
	padding.PaddingTop = UDim.new(0, 8)
	padding.PaddingBottom = UDim.new(0, 8)
	padding.Parent = label
	local corner = Instance.new("UICorner")
	corner.CornerRadius = Theme.Corner
	corner.Parent = label
	label.Parent = list
	task.delay(SHOW_SECONDS, function()
		local tween = TweenService:Create(
			label,
			TweenInfo.new(0.4),
			{ TextTransparency = 1, BackgroundTransparency = 1 }
		)
		tween.Completed:Once(function()
			label:Destroy()
		end)
		tween:Play()
	end)
end

function Toasts.Start()
	local player = Players.LocalPlayer
	list = Instance.new("Frame")
	list.Name = "Avisos"
	list.AnchorPoint = Vector2.new(0.5, 0)
	list.Position = UDim2.new(0.5, 0, 0, 96)
	list.AutomaticSize = Enum.AutomaticSize.XY
	list.BackgroundTransparency = 1
	local layout = Instance.new("UIListLayout")
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0, 6)
	layout.Parent = list
	list.Parent = Root.Gui()

	local function watch(name: string, onUp: (number, number) -> ())
		local last = player:GetAttribute(name)
		local lastCharacter = player:GetAttribute("Personaje")
		player:GetAttributeChangedSignal(name):Connect(function()
			local value = player:GetAttribute(name)
			local character = player:GetAttribute("Personaje")
			-- Un cambio de personaje o un reinicio no es subir de nivel.
			if
				type(value) == "number"
				and type(last) == "number"
				and value > last
				and character == lastCharacter
			then
				onUp(value, value - last)
			end
			last = value
			lastCharacter = character
		end)
	end

	watch("NivelPartida", function(level: number, levels: number)
		Toasts.Show(`¡Nivel {level}! +{levels} {if levels == 1 then "punto" else "puntos"}`)
	end)
	watch("NivelPersonaje", function(level: number, levels: number)
		local id = player:GetAttribute("Personaje")
		local def = if type(id) == "string" then GameData.Character(id) else nil
		local name = if def then def.displayName else "El personaje"
		Toasts.Show(
			`{name} sube al nivel {level} · +{levels * RunLevel.TreePointsPerCharacterLevel} puntos de árbol`,
			Theme.Text
		)
	end)
end

return Toasts
