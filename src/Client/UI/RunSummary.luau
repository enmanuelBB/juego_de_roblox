--!strict
-- Resumen de la partida en el Game Over (fase 6, proyecto 1). Lo arma el servidor en el atributo Resumen (JSON) de
-- cada jugador: ronda, tiempo extra, duración, enemigos derrotados del equipo, oro ganado, mejoras compradas y, desde
-- el proyecto 2, el nivel de partida, la XP, el nivel del personaje y los puntos de árbol. Sigue a
-- GameOverScreenUI.cs de Unity, sin la cámara lenta ni la animación de los números (por ahora). "Reiniciar" (o Enter) pide reiniciar, como el HUD de prueba.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fusion = require(ReplicatedStorage.Packages.Fusion)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunStats = require(Shared.Rules.RunStats)
local GameData = require(Shared.Data.GameData)
local Remotes = require(Shared.Net.Remotes)
local Theme = require(script.Parent.Theme)
local Components = require(script.Parent.Components)
local Root = require(script.Parent.Root)
local GoldHud = require(script.Parent.GoldHud)

local Children = Fusion.Children

local RunSummary = {}

local NAME = "Resumen"
local ROW_WIDTH = 620

local player = Players.LocalPlayer
local panelScope: any = nil

local function decode(): { [string]: any }?
	local raw = player:GetAttribute("Resumen")
	if type(raw) ~= "string" then
		return nil
	end
	local ok, data = pcall(HttpService.JSONDecode, HttpService, raw)
	return if ok and type(data) == "table" then data else nil
end

local function row(scope: any, order: number, label: string, value: string, highlight: boolean?): Frame
	return scope:New("Frame")({
		Name = label,
		LayoutOrder = order,
		Size = UDim2.fromOffset(ROW_WIDTH, 40),
		BackgroundTransparency = 1,
		[Children] = {
			Components.Label(scope, { Text = label, TextColor3 = Theme.Muted }),
			Components.Label(scope, {
				Text = value,
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.fromScale(1, 0),
				TextXAlignment = Enum.TextXAlignment.Right,
				FontFace = Theme.FontBold,
				TextColor3 = if highlight then Theme.Gold else Theme.Text,
			}),
		},
	})
end

-- "Guts: sube del nivel 4 al 6" (RunStats.Format.Level, como el resumen de Unity).
local function characterLine(data: { [string]: any }): string
	local id = player:GetAttribute("Personaje")
	local def = if type(id) == "string" then GameData.Character(id) else nil
	local from = tonumber(data.charLevelFrom) or 1
	local to = tonumber(data.charLevelTo) or from
	return RunStats.Format.Level(if def then def.displayName else "Personaje", from, to)
end

local function hide()
	if panelScope then
		panelScope:doCleanup()
		panelScope = nil
		Root.CloseMenu(NAME)
	end
end

local function show(data: { [string]: any })
	hide()
	local scope = Fusion.scoped(Fusion)
	panelScope = scope
	local subtitle = `{data.mode} · {data.zone} · ronda {data.round}`
	if type(data.overtime) == "number" and data.overtime > 0 then
		subtitle ..= ` (+{data.overtime} s de tiempo extra)`
	end
	local restart = Components.Button(scope, {
		Name = "Reiniciar",
		LayoutOrder = 20,
		Text = "Reiniciar (Enter)",
		Size = UDim2.fromOffset(ROW_WIDTH, Theme.ButtonHeight),
		Color = Theme.Accent,
		OnClick = function()
			Remotes.Get("Restart"):FireServer()
		end,
	})
	Components.Panel(scope, {
		Name = "ResumenPartida",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		AutomaticSize = Enum.AutomaticSize.XY,
		Parent = Root.Gui(),
		[Children] = {
			scope:New("UIListLayout")({
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 10),
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
			}),
			Components.Label(scope, {
				LayoutOrder = 1,
				Text = "LA BASE HA CAÍDO",
				FontFace = Theme.FontBold,
				TextSize = 56,
				TextColor3 = Theme.Accent,
			}),
			Components.Label(scope, { LayoutOrder = 2, Text = subtitle, TextColor3 = Theme.Muted }),
			row(scope, 3, "Duración", RunStats.Format.Duration(tonumber(data.seconds) or 0)),
			row(scope, 4, "Enemigos derrotados (equipo)", GoldHud.Money(tonumber(data.kills) or 0)),
			row(scope, 5, "Oro ganado", GoldHud.Money(tonumber(data.gold) or 0), true),
			row(scope, 6, "Mejoras compradas", tostring(tonumber(data.upgrades) or 0)),
			row(scope, 7, "Nivel de partida", tostring(tonumber(data.runLevel) or 1)),
			row(scope, 8, "XP ganada", GoldHud.Money(tonumber(data.xp) or 0)),
			row(scope, 9, "Personaje", characterLine(data)),
			row(scope, 10, "Puntos de árbol", `+{tonumber(data.treePoints) or 0}`, true),
			restart,
		},
	})
	-- B no lo cierra: solo se sale reiniciando.
	Root.OpenMenu(NAME, function() end, restart)
end

local function refresh()
	local data = decode()
	if data then
		show(data)
	else
		hide()
	end
end

function RunSummary.Start()
	player:GetAttributeChangedSignal("Resumen"):Connect(refresh)
	refresh()
end

return RunSummary
