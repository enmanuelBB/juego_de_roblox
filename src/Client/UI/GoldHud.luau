--!strict
-- Oro de la partida arriba a la derecha (fase 6), con un "+N" que sube y se desvanece cada vez que entra oro (lo que
-- en Unity era FloatingTextManager, que en Roblox queda solo para el dinero). Lo que entra en 0,2 s se suma en un
-- solo "+N", para que una horda que muere junta no llene la pantalla.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Fusion = require(ReplicatedStorage.Packages.Fusion)
local Theme = require(script.Parent.Theme)
local Root = require(script.Parent.Root)

local Children = Fusion.Children

local GoldHud = {}

local GROUP_SECONDS = 0.2
local POP_SECONDS = 0.6

-- Miles con punto, como HudFormat.Money de Unity en español ("3.140").
function GoldHud.Money(amount: number): string
	local text = tostring(math.floor(amount))
	local out = text:reverse():gsub("(%d%d%d)", "%1."):reverse()
	return (out:gsub("^%.", ""))
end

function GoldHud.Start()
	local player = Players.LocalPlayer
	local scope = Fusion.scoped(Fusion)
	local gold = scope:Value((player:GetAttribute("Oro") :: number?) or 0)

	local popups: Frame
	local frame = scope:New("Frame")({
		Name = "Oro",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -24, 0, 16),
		Size = UDim2.fromOffset(260, 56),
		BackgroundTransparency = 1,
		Parent = Root.Gui(),
		[Children] = {
			scope:New("TextLabel")({
				Name = "Total",
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				FontFace = Theme.FontBold,
				TextSize = 34,
				TextColor3 = Theme.Gold,
				TextStrokeTransparency = 0.5,
				TextXAlignment = Enum.TextXAlignment.Right,
				Text = scope:Computed(function(use: any): string
					return `Oro  {GoldHud.Money(use(gold))}`
				end),
			}),
			scope:New("Frame")({
				Name = "Entradas",
				Position = UDim2.fromScale(0, 1),
				Size = UDim2.new(1, 0, 0, 40),
				BackgroundTransparency = 1,
			}),
		},
	})
	popups = frame:FindFirstChild("Entradas") :: Frame

	local pending = 0
	local function pop(amount: number)
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.FontFace = Theme.FontBold
		label.TextSize = 28
		label.TextColor3 = Theme.Gold
		label.TextStrokeTransparency = 0.6
		label.TextXAlignment = Enum.TextXAlignment.Right
		label.Text = `+{GoldHud.Money(amount)}`
		label.Parent = popups
		local tween = TweenService:Create(
			label,
			TweenInfo.new(POP_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Position = UDim2.fromOffset(0, -20), TextTransparency = 1, TextStrokeTransparency = 1 }
		)
		tween.Completed:Once(function()
			label:Destroy()
		end)
		tween:Play()
	end

	local last = Fusion.peek(gold)
	player:GetAttributeChangedSignal("Oro"):Connect(function()
		local now = (player:GetAttribute("Oro") :: number?) or 0
		gold:set(now)
		local delta = now - last
		last = now
		if delta <= 0 then
			return -- gastar o reiniciar no muestra nada
		end
		if pending == 0 then
			task.delay(GROUP_SECONDS, function()
				pop(pending)
				pending = 0
			end)
		end
		pending += delta
	end)
end

return GoldHud
