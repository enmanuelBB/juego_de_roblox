--!strict
-- Nivel de partida abajo al centro (fase 6, proyecto 2): "Nivel N", la barra de XP y los puntos sin gastar, y Q, E, F
-- con su rango y un "+" para subirlas (estilo LoL; pedido del usuario: también en plena ronda). En PC el "+" se toca
-- con el ratón cuando está suelto, o se usa Ctrl+Q/E/F; en el celular, el "+" va encima de cada botón táctil.
-- Si se puede subir se calcula aquí con Progression solo para mostrarlo; el servidor vuelve a validar.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fusion = require(ReplicatedStorage.Packages.Fusion)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared.Data.GameData)
local Progression = require(Shared.Rules.Progression)
local Remotes = require(Shared.Net.Remotes)
local Theme = require(script.Parent.Theme)
local Components = require(script.Parent.Components)
local Root = require(script.Parent.Root)
local Input = require(script.Parent.Parent.Input)

local Children = Fusion.Children

local LevelHud = {}

local KEYS = { "Q", "E", "F" }

function LevelHud.Start()
	local player = Players.LocalPlayer
	local scope = Fusion.scoped(Fusion)

	local function attr(name: string, default: any): any
		local value = scope:Value(player:GetAttribute(name) or default)
		player:GetAttributeChangedSignal(name):Connect(function()
			value:set(player:GetAttribute(name) or default)
		end)
		return value
	end

	local level = attr("NivelPartida", 1)
	local xp = attr("XpPartida", 0)
	local nextXp = attr("XpPartidaSiguiente", 100)
	local points = attr("PuntosPartida", 0)
	local bleed = attr("NivelSangrado", 1)
	local downed = attr("Caido", false)
	local characterId = attr("Personaje", "")
	local ranks = { attr("Rango1", 0), attr("Rango2", 0), attr("Rango3", 0) }

	-- Si la casilla se puede subir ahora (mismas reglas que el servidor).
	local function canUpgrade(slot: number): any
		return scope:Computed(function(use: any): boolean
			local def = GameData.Character(use(characterId))
			local abilityId = def and def.abilities[slot]
			local ability = abilityId and GameData.Ability(abilityId)
			if ability == nil or use(downed) then
				return false
			end
			local state = {
				level = use(level),
				xp = 0,
				abilityRanks = { use(ranks[1]), use(ranks[2]), use(ranks[3]) },
				bleedLevel = use(bleed),
			}
			return Progression.CanUpgradeAbility(state, slot, ability.kind) == "None"
		end)
	end

	local slots = {}
	for slot, key in KEYS do
		local can = canUpgrade(slot)
		local function spend()
			Remotes.Get("SpendAbilityPoint"):FireServer(slot)
		end
		table.insert(
			slots,
			scope:New("Frame")({
				Name = key,
				LayoutOrder = slot,
				Size = UDim2.fromOffset(84, 84),
				BackgroundColor3 = Theme.Panel,
				BackgroundTransparency = 0.2,
				[Children] = {
					scope:New("UICorner")({ CornerRadius = Theme.Corner }),
					Components.Label(scope, {
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(0.5, 0.45),
						TextXAlignment = Enum.TextXAlignment.Center,
						FontFace = Theme.FontBold,
						Text = key,
						TextColor3 = scope:Computed(function(use: any): Color3
							return if use(ranks[slot]) > 0 then Theme.Text else Theme.DisabledText
						end),
					}),
					Components.Label(scope, {
						AnchorPoint = Vector2.new(0.5, 1),
						Position = UDim2.new(0.5, 0, 1, -4),
						TextXAlignment = Enum.TextXAlignment.Center,
						TextSize = Theme.SmallSize,
						TextColor3 = Theme.Muted,
						Text = scope:Computed(function(use: any): string
							local rank = use(ranks[slot])
							return if rank > 0 then `R{rank}` else "bloq."
						end),
					}),
					Components.Button(scope, {
						Name = "Mas",
						Text = "+",
						Size = UDim2.fromOffset(44, 44),
						Color = Theme.Gold,
						TextColor = Theme.Background,
						Enabled = can,
						OnClick = spend,
					}),
				},
			})
		)
		-- En el celular, el mismo "+" encima del botón táctil de la habilidad.
		local touch = Input.TouchButton(key)
		if touch then
			local plus = Components.Button(scope, {
				Name = "Mas",
				Text = "+",
				Size = UDim2.fromOffset(40, 40),
				Color = Theme.Gold,
				TextColor = Theme.Background,
				Enabled = can,
				OnClick = spend,
			})
			plus.AnchorPoint = Vector2.new(0.5, 1)
			plus.Position = UDim2.new(0.5, 0, 0, -4)
			scope:Hydrate(plus)({
				Visible = can,
				Parent = touch,
			})
		end
	end

	local root = scope:New("Frame")({
		Name = "NivelPartida",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		Parent = Root.Gui(),
		[Children] = {
			scope:New("UIListLayout")({
				SortOrder = Enum.SortOrder.LayoutOrder,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				Padding = UDim.new(0, 6),
			}),
			scope:New("Frame")({
				Name = "Habilidades",
				LayoutOrder = 1,
				AutomaticSize = Enum.AutomaticSize.XY,
				BackgroundTransparency = 1,
				[Children] = {
					scope:New("UIListLayout")({
						FillDirection = Enum.FillDirection.Horizontal,
						Padding = UDim.new(0, 10),
						SortOrder = Enum.SortOrder.LayoutOrder,
					}),
					slots :: any,
				},
			}),
			Components.Label(scope, {
				LayoutOrder = 2,
				FontFace = Theme.FontBold,
				TextStrokeTransparency = 0.5,
				Text = scope:Computed(function(use: any): string
					local p = use(points)
					local text = `Nivel {use(level)}`
					if p > 0 then
						text ..= `  ·  +{p} {if p == 1 then "punto" else "puntos"} (Ctrl+Q/E/F)`
					end
					return text
				end),
				TextColor3 = scope:Computed(function(use: any): Color3
					return if use(points) > 0 then Theme.Gold else Theme.Text
				end),
			}),
			scope:New("Frame")({
				Name = "BarraXp",
				LayoutOrder = 3,
				Size = UDim2.fromOffset(372, 10),
				BackgroundColor3 = Theme.Disabled,
				BorderSizePixel = 0,
				[Children] = {
					scope:New("UICorner")({ CornerRadius = UDim.new(1, 0) }),
					scope:New("Frame")({
						Name = "Relleno",
						BackgroundColor3 = Theme.Gold,
						BorderSizePixel = 0,
						Size = scope:Computed(function(use: any): UDim2
							local need = use(nextXp)
							return UDim2.fromScale(
								if need > 0 then math.clamp(use(xp) / need, 0, 1) else 1,
								1
							)
						end),
						[Children] = { scope:New("UICorner")({ CornerRadius = UDim.new(1, 0) }) },
					}),
				},
			}),
		},
	})
	-- El "+" de cada casilla va arriba a la derecha y solo se ve si se puede subir.
	for _, slotFrame in (root:FindFirstChild("Habilidades") :: Instance):GetChildren() do
		local plus = slotFrame:FindFirstChild("Mas")
		if plus and plus:IsA("GuiObject") then
			plus.AnchorPoint = Vector2.new(1, 0)
			plus.Position = UDim2.new(1, 8, 0, -8)
			local slot = table.find(KEYS, slotFrame.Name)
			if slot then
				scope:Hydrate(plus)({ Visible = canUpgrade(slot) })
			end
		end
	end
end

return LevelHud
