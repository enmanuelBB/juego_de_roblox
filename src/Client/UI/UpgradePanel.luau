--!strict
-- Panel de Mejoras (fase 6, proyecto 2; reemplaza al menú de la estación del proyecto 1). Sin mesa: aparece solo al
-- empezar la pausa entre rondas y en la espera antes de la partida, y se cierra solo al empezar la ronda (decisión del
-- usuario del 2026-12-01). También se abre y cierra con el botón "Mejoras" de arriba o con M.
--   * Habilidades: Q, E, F (y el sangrado de Alucard) con su rango de la partida y "+1" para gastar un punto de nivel
--     de partida (Progression; el servidor vuelve a validar).
--   * Arma: las mejoras de oro (UpgradePreview), solo en la pausa.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fusion = require(ReplicatedStorage.Packages.Fusion)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared.Data.GameData)
local CharacterDefinition = require(Shared.Data.CharacterDefinition)
local UpgradePreview = require(Shared.Rules.UpgradePreview)
local Progression = require(Shared.Rules.Progression)
local Remotes = require(Shared.Net.Remotes)
local Theme = require(script.Parent.Theme)
local Components = require(script.Parent.Components)
local Root = require(script.Parent.Root)
local GoldHud = require(script.Parent.GoldHud)

local Children = Fusion.Children

local UpgradePanel = {}

local NAME = "Mejoras"
local COLUMN_WIDTH = 230
local ROW_WIDTH = 4 * COLUMN_WIDTH + 3 * 20

local player = Players.LocalPlayer
local panelScope: any = nil

local function number(name: string): number
	local value = player:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

local function character(): any?
	local id = player:GetAttribute("Personaje")
	return if type(id) == "string" then GameData.Character(id) else nil
end

local function weaponOf(def: any): any?
	local weaponId = def and def.startingWeapons and def.startingWeapons[1]
	return if weaponId then GameData.Weapon(weaponId) else nil
end

-- El estado de la partida tal como lo publica el servidor, con la forma que usa Progression.
local function runState(use: any, attrs: any): any
	return {
		level = use(attrs.NivelPartida),
		xp = 0,
		abilityRanks = { use(attrs.Rango1), use(attrs.Rango2), use(attrs.Rango3) },
		bleedLevel = use(attrs.NivelSangrado),
	}
end

function UpgradePanel.IsOpen(): boolean
	return panelScope ~= nil
end

function UpgradePanel.Close()
	if panelScope then
		panelScope:doCleanup()
		panelScope = nil
		Root.CloseMenu(NAME)
	end
end

-- Una fila de habilidad: nombre, rango, tope por nivel y "+1".
local function abilityRow(scope: any, attrs: any, slot: number, ability: any, order: number): any
	local key = ({ "Q", "E", "F" })[slot]
	local reason = scope:Computed(function(use: any): string
		return Progression.CanUpgradeAbility(runState(use, attrs), slot, ability.kind)
	end)
	return scope:New("Frame")({
		Name = key,
		LayoutOrder = order,
		Size = UDim2.fromOffset(ROW_WIDTH, 52),
		BackgroundTransparency = 1,
		[Children] = {
			Components.Label(scope, { Text = `{key}  {ability.abilityName}`, FontFace = Theme.FontBold }),
			Components.Label(scope, {
				Position = UDim2.fromOffset(380, 0),
				TextColor3 = Theme.Muted,
				Text = scope:Computed(function(use: any): string
					local rank = use(attrs[`Rango{slot}`])
					local max = Progression.MaxRank(ability.kind)
					local text = `Rango {rank}/{max}`
					if use(reason) == "LevelTooLow" then
						text ..= ` · rango {rank + 1} en nivel {Progression.LevelRequiredForRank(
							ability.kind,
							rank + 1
						)}`
					end
					return text
				end),
			}),
			Components.Button(scope, {
				Name = "Subir",
				Text = "+1",
				Size = UDim2.fromOffset(120, 48),
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.fromScale(1, 0),
				Enabled = scope:Computed(function(use: any): boolean
					return use(reason) == "None"
				end),
				OnClick = function()
					Remotes.Get("SpendAbilityPoint"):FireServer(slot)
				end,
			}),
		},
	})
end

local function bleedRow(scope: any, attrs: any, order: number): any
	local reason = scope:Computed(function(use: any): string
		return Progression.CanUpgradeBleed(runState(use, attrs))
	end)
	return scope:New("Frame")({
		Name = "Sangrado",
		LayoutOrder = order,
		Size = UDim2.fromOffset(ROW_WIDTH, 52),
		BackgroundTransparency = 1,
		[Children] = {
			Components.Label(scope, { Text = "Sangrado (tope de pilas)", FontFace = Theme.FontBold }),
			Components.Label(scope, {
				Position = UDim2.fromOffset(380, 0),
				TextColor3 = Theme.Muted,
				Text = scope:Computed(function(use: any): string
					return `Nivel {use(attrs.NivelSangrado)}/{Progression.MaxBleedLevel}`
				end),
			}),
			Components.Button(scope, {
				Name = "Subir",
				Text = "+1",
				Size = UDim2.fromOffset(120, 48),
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.fromScale(1, 0),
				Enabled = scope:Computed(function(use: any): boolean
					return use(reason) == "None"
				end),
				OnClick = function()
					Remotes.Get("SpendAbilityPoint"):FireServer("bleed")
				end,
			}),
		},
	})
end

-- Una columna de mejora de arma (la del proyecto 1).
local function weaponColumn(scope: any, attrs: any, weapon: any, kind: string, order: number): any
	local preview = scope:Computed(function(use: any): UpgradePreview.Preview
		return UpgradePreview.Of(weapon, kind :: any, use(attrs[`Mejora{kind}`]))
	end)
	return scope:New("Frame")({
		Name = kind,
		LayoutOrder = order,
		Size = UDim2.fromOffset(COLUMN_WIDTH, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		[Children] = {
			scope:New("UIListLayout")({
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 6),
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
			}),
			Components.Label(scope, {
				LayoutOrder = 1,
				FontFace = Theme.FontBold,
				Text = scope:Computed(function(use: any): string
					return Theme.Upper(use(preview).Label)
				end),
			}),
			Components.Label(scope, {
				LayoutOrder = 2,
				TextSize = Theme.SmallSize,
				TextColor3 = Theme.Muted,
				Text = scope:Computed(function(use: any): string
					local p = use(preview)
					return if p.Next
						then `Nv {p.Level}/{p.Max} · {p.Now} → {p.Next}`
						else `Nv {p.Level}/{p.Max} · {p.Now}`
				end),
			}),
			Components.Button(scope, {
				LayoutOrder = 3,
				Name = "Comprar",
				Text = scope:Computed(function(use: any): string
					local p = use(preview)
					return if p.Price then GoldHud.Money(p.Price) else "MÁX"
				end),
				Enabled = scope:Computed(function(use: any): boolean
					local p = use(preview)
					return p.Price ~= nil and use(attrs.Oro) >= p.Price
				end),
				OnClick = function()
					Remotes.Get("BuyUpgrade"):FireServer(kind)
				end,
			}),
		},
	})
end

function UpgradePanel.Open()
	local def = character()
	if panelScope or def == nil then
		return
	end
	local scope = Fusion.scoped(Fusion)
	panelScope = scope
	-- Atributos del jugador como estado de Fusion.
	local attrs: { [string]: any } = {}
	local names = { "NivelPartida", "PuntosPartida", "Rango1", "Rango2", "Rango3", "NivelSangrado", "Oro" }
	for _, kind in { "FireRate", "Reload", "Damage", "Bleed" } do
		table.insert(names, `Mejora{kind}`)
	end
	for _, name in names do
		local value = scope:Value(number(name))
		attrs[name] = value
		table.insert(
			scope,
			player:GetAttributeChangedSignal(name):Connect(function()
				value:set(number(name))
			end)
		)
	end

	local items: { any } = {}
	table.insert(
		items,
		Components.Label(scope, {
			LayoutOrder = 1,
			FontFace = Theme.FontBold,
			TextSize = Theme.TitleSize,
			Text = "MEJORAS",
		})
	)
	table.insert(
		items,
		Components.Label(scope, {
			LayoutOrder = 2,
			TextColor3 = Theme.Gold,
			Text = scope:Computed(function(use: any): string
				local points = use(attrs.PuntosPartida)
				return `HABILIDADES · Nivel de partida {use(attrs.NivelPartida)} · {points} {if points
						== 1
					then "punto"
					else "puntos"}   (Ctrl+Q/E/F en plena ronda)`
			end),
		})
	)
	local order = 3
	local first: any = nil
	for slot, abilityId in def.abilities do
		local ability = GameData.Ability(abilityId)
		if ability then
			local row = abilityRow(scope, attrs, slot, ability, order)
			first = first or row:FindFirstChild("Subir")
			table.insert(items, row)
			order += 1
		end
	end
	if CharacterDefinition.AppliesBleed(def) then
		table.insert(items, bleedRow(scope, attrs, order))
		order += 1
	end

	local weapon = weaponOf(def)
	if workspace:GetAttribute("Fase") == "Pausa" and weapon then
		table.insert(
			items,
			Components.Label(scope, {
				LayoutOrder = order,
				TextColor3 = Theme.Gold,
				Text = scope:Computed(function(use: any): string
					return `ARMA · {weapon.weaponName} · Oro {GoldHud.Money(use(attrs.Oro))}`
				end),
			})
		)
		local columns = {}
		for i, kind in UpgradePreview.Kinds(weapon) do
			table.insert(columns, weaponColumn(scope, attrs, weapon, kind, i))
		end
		table.insert(
			items,
			scope:New("Frame")({
				Name = "Arma",
				LayoutOrder = order + 1,
				AutomaticSize = Enum.AutomaticSize.XY,
				BackgroundTransparency = 1,
				[Children] = {
					scope:New("UIListLayout")({
						FillDirection = Enum.FillDirection.Horizontal,
						SortOrder = Enum.SortOrder.LayoutOrder,
						Padding = UDim.new(0, 20),
					}),
					columns :: any,
				},
			})
		)
	end
	table.insert(
		items,
		Components.Label(scope, {
			LayoutOrder = 99,
			TextSize = Theme.SmallSize,
			TextColor3 = Theme.Muted,
			Text = "M o B: cerrar · se cierra solo al empezar la ronda",
		})
	)

	local closeButton = Components.Button(scope, {
		Name = "Cerrar",
		Text = "×",
		Size = UDim2.fromOffset(56, 56),
		Color = Theme.Accent,
		OnClick = UpgradePanel.Close,
	})
	closeButton.AnchorPoint = Vector2.new(1, 0)
	closeButton.Position = UDim2.fromScale(1, 0)

	Components.Panel(scope, {
		Name = "PanelMejoras",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.55),
		AutomaticSize = Enum.AutomaticSize.XY,
		Parent = Root.Gui(),
		[Children] = {
			scope:New("UIListLayout")({
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 8),
			}),
			items :: any,
			scope:New("Frame")({
				Name = "CerrarZona",
				LayoutOrder = 0,
				Size = UDim2.fromOffset(ROW_WIDTH, 0),
				BackgroundTransparency = 1,
				[Children] = { closeButton },
			}),
		},
	})
	Root.OpenMenu(NAME, UpgradePanel.Close, first)
end

function UpgradePanel.Toggle()
	if UpgradePanel.IsOpen() then
		UpgradePanel.Close()
	else
		local phase = workspace:GetAttribute("Fase")
		if phase == "Pausa" or phase == "Espera" then
			UpgradePanel.Open()
		end
	end
end

local function onPhase()
	local phase = workspace:GetAttribute("Fase")
	UpgradePanel.Close()
	if phase == "Pausa" or phase == "Espera" then
		UpgradePanel.Open()
	end
end

function UpgradePanel.Start()
	workspace:GetAttributeChangedSignal("Fase"):Connect(onPhase)
	-- Cambiar de personaje (en la espera) rehace el panel con sus habilidades y su arma.
	player:GetAttributeChangedSignal("Personaje"):Connect(function()
		if UpgradePanel.IsOpen() then
			UpgradePanel.Close()
			UpgradePanel.Open()
		end
	end)
	task.defer(onPhase)
end

return UpgradePanel
