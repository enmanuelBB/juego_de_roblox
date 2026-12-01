--!strict
-- Menú de la estación de mejoras (fase 6, proyecto 1). Se abre con el ProximityPrompt de la estación
-- (workspace.Blockout.BLOCKOUT_EstacionMejoras) y se cierra con ×, con B, con la tecla del prompt otra vez, al alejarse
-- o al caer. Una columna por mejora del arma del personaje (UpgradePreview): nombre, nivel, el stat ahora y con el
-- siguiente nivel, y el botón con el precio (deshabilitado si no alcanza el oro, "MÁX" en el tope). El servidor
-- valida y cobra (BuyUpgrade); el menú se refresca con los atributos Oro y Mejora<Tipo>.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Fusion = require(ReplicatedStorage.Packages.Fusion)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared.Data.GameData)
local UpgradePreview = require(Shared.Rules.UpgradePreview)
local Remotes = require(Shared.Net.Remotes)
local Theme = require(script.Parent.Theme)
local Components = require(script.Parent.Components)
local Root = require(script.Parent.Root)
local GoldHud = require(script.Parent.GoldHud)

local Children = Fusion.Children

local UpgradeMenu = {}

local NAME = "Mejoras"
local STATION = "BLOCKOUT_EstacionMejoras"
local CLOSE_DISTANCE = 14 -- studs desde la estación
local COLUMN_WIDTH = 230

local player = Players.LocalPlayer
local panel: Frame? = nil
local panelScope: any = nil

local function station(): BasePart?
	local blockout = workspace:FindFirstChild("Blockout")
	local part = blockout and blockout:FindFirstChild(STATION)
	return if part and part:IsA("BasePart") then part else nil
end

local function weaponOf(): any?
	local id = player:GetAttribute("Personaje")
	local character = if type(id) == "string" then GameData.Character(id) else nil
	local weaponId = character and character.startingWeapons and character.startingWeapons[1]
	return if weaponId then GameData.Weapon(weaponId) else nil
end

local function attributeNumber(name: string): number
	local value = player:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

function UpgradeMenu.IsOpen(): boolean
	return panel ~= nil
end

function UpgradeMenu.Close()
	if panelScope then
		panelScope:doCleanup()
		panelScope = nil
	end
	panel = nil
	Root.CloseMenu(NAME)
end

-- Una columna: nombre, nivel, ahora → después y el botón de compra.
local function column(
	scope: any,
	weapon: any,
	kind: string,
	order: number,
	gold: any,
	levels: any
): (Frame, TextButton)
	local preview = scope:Computed(function(use: any): UpgradePreview.Preview
		return UpgradePreview.Of(weapon, kind :: any, use(levels[kind]))
	end)
	local button = Components.Button(scope, {
		Name = kind,
		LayoutOrder = 4,
		Text = scope:Computed(function(use: any): string
			local p = use(preview)
			return if p.Price then GoldHud.Money(p.Price) else "MÁX"
		end),
		Enabled = scope:Computed(function(use: any): boolean
			local p = use(preview)
			return p.Price ~= nil and use(gold) >= p.Price
		end),
		OnClick = function()
			Remotes.Get("BuyUpgrade"):FireServer(kind)
		end,
	})
	local frame = scope:New("Frame")({
		Name = kind,
		LayoutOrder = order,
		Size = UDim2.fromOffset(COLUMN_WIDTH, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		[Children] = {
			scope:New("UIListLayout")({
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 8),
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
				TextColor3 = Theme.Muted,
				TextSize = Theme.SmallSize,
				Text = scope:Computed(function(use: any): string
					local p = use(preview)
					return `Nivel {p.Level}/{p.Max}`
				end),
			}),
			Components.Label(scope, {
				LayoutOrder = 3,
				TextSize = Theme.SmallSize,
				Text = scope:Computed(function(use: any): string
					local p = use(preview)
					return if p.Next then `{p.Now} → {p.Next}` else p.Now
				end),
			}),
			button,
		},
	})
	return frame, button
end

function UpgradeMenu.Open()
	local weapon = weaponOf()
	if panel or weapon == nil or player:GetAttribute("Caido") == true then
		return
	end
	local scope = Fusion.scoped(Fusion)
	panelScope = scope
	local gold = scope:Value(attributeNumber("Oro"))
	local levels = {}
	for _, kind in UpgradePreview.Kinds(weapon) do
		levels[kind] = scope:Value(attributeNumber(`Mejora{kind}`))
		table.insert(
			scope,
			player:GetAttributeChangedSignal(`Mejora{kind}`):Connect(function()
				levels[kind]:set(attributeNumber(`Mejora{kind}`))
			end)
		)
	end
	table.insert(
		scope,
		player:GetAttributeChangedSignal("Oro"):Connect(function()
			gold:set(attributeNumber("Oro"))
		end)
	)

	local columns = {}
	local first: TextButton? = nil
	for i, kind in UpgradePreview.Kinds(weapon) do
		local frame, button = column(scope, weapon, kind, i, gold, levels)
		table.insert(columns, frame)
		first = first or button
	end

	local built = Components.Panel(scope, {
		Name = "MenuMejoras",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		Parent = Root.Gui(),
		[Children] = {
			scope:New("UIListLayout")({
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 14),
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
			}),
			scope:New("Frame")({
				Name = "Cabecera",
				LayoutOrder = 1,
				Size = UDim2.fromOffset(COLUMN_WIDTH * #columns + 20 * (#columns - 1), 56),
				BackgroundTransparency = 1,
				[Children] = {
					Components.Label(scope, {
						Text = `MEJORAR ARMA · {weapon.weaponName}`,
						FontFace = Theme.FontBold,
						TextSize = Theme.TitleSize,
						Position = UDim2.fromScale(0, 0.5),
						AnchorPoint = Vector2.new(0, 0.5),
					}),
					Components.Button(scope, {
						Name = "Cerrar",
						Text = "×",
						Size = UDim2.fromOffset(56, 56),
						Color = Theme.Accent,
						OnClick = UpgradeMenu.Close,
					}),
				},
			}),
			Components.Label(scope, {
				LayoutOrder = 2,
				Text = scope:Computed(function(use: any): string
					return `Oro  {GoldHud.Money(use(gold))}`
				end),
				TextColor3 = Theme.Gold,
			}),
			scope:New("Frame")({
				Name = "Columnas",
				LayoutOrder = 3,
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
			}),
			Components.Label(scope, {
				LayoutOrder = 4,
				Text = "B o ×: cerrar",
				TextColor3 = Theme.Muted,
				TextSize = Theme.SmallSize,
			}),
		},
	})
	-- El botón de cerrar va a la derecha de la cabecera.
	panel = built
	local header = built:FindFirstChild("Cabecera")
	local close = header and header:FindFirstChild("Cerrar")
	if close and close:IsA("GuiObject") then
		close.AnchorPoint = Vector2.new(1, 0)
		close.Position = UDim2.fromScale(1, 0)
	end
	Root.OpenMenu(NAME, UpgradeMenu.Close, first)
end

function UpgradeMenu.Start()
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
		local parent = prompt.Parent
		if parent and parent.Name == STATION then
			if UpgradeMenu.IsOpen() then
				UpgradeMenu.Close()
			else
				UpgradeMenu.Open()
			end
		end
	end)
	-- Cambiar de personaje (en el Game Over) rehace el menú con el arma nueva.
	player:GetAttributeChangedSignal("Personaje"):Connect(function()
		if UpgradeMenu.IsOpen() then
			UpgradeMenu.Close()
			UpgradeMenu.Open()
		end
	end)
	RunService.Heartbeat:Connect(function()
		if not UpgradeMenu.IsOpen() then
			return
		end
		local part = station()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local far = part == nil
			or root == nil
			or ((root :: BasePart).Position - part.Position).Magnitude > CLOSE_DISTANCE
		if far or player:GetAttribute("Caido") == true then
			UpgradeMenu.Close()
		end
	end)
end

return UpgradeMenu
