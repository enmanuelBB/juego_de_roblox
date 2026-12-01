--!strict
-- Barra de arriba al centro (fase 6, proyecto 2; pedido del usuario): el ritmo de la partida según la fase que publica
-- el servidor (atributo Fase de workspace).
--   Espera:      "Esperando jugadores"  [Empezar partida 0/2]  [Mejoras]
--   CuentaAtras: "La ronda 1 empieza en 2"
--   Pausa:       "Siguiente oleada · 14 s"  [Listo 1/2]  [Mejoras]
-- Los botones votan (VoteStart / VoteReady); tocar otra vez quita el voto. Para empezar votan todos; para saltar la
-- pausa, todos los de pie. Con el ratón bloqueado, Enter vota y M abre las Mejoras.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Fusion = require(ReplicatedStorage.Packages.Fusion)
local Remotes = require(ReplicatedStorage:WaitForChild("Shared").Net.Remotes)
local Theme = require(script.Parent.Theme)
local Components = require(script.Parent.Components)
local Root = require(script.Parent.Root)
local UpgradePanel = require(script.Parent.UpgradePanel)

local Children = Fusion.Children

local TopBar = {}

function TopBar.Start()
	local player = Players.LocalPlayer
	local scope = Fusion.scoped(Fusion)

	local function attr(instance: Instance, name: string, default: any): any
		local value = scope:Value(instance:GetAttribute(name) or default)
		instance:GetAttributeChangedSignal(name):Connect(function()
			value:set(instance:GetAttribute(name) or default)
		end)
		return value
	end

	local phase = attr(workspace, "Fase", "")
	local round = attr(workspace, "Ronda", 0)
	local endsAt = attr(workspace, "PausaTermina", 0)
	local votes = attr(workspace, "Votos", 0)
	local needed = attr(workspace, "VotosNecesarios", 0)
	local voted = attr(player, "Voto", false)
	local now = scope:Value(workspace:GetServerTimeNow())
	RunService.Heartbeat:Connect(function()
		now:set(workspace:GetServerTimeNow())
	end)

	local function seconds(use: any): number
		return math.max(0, math.ceil(use(endsAt) - use(now)))
	end

	local showVote = scope:Computed(function(use: any): boolean
		local p = use(phase)
		return p == "Espera" or p == "Pausa"
	end)

	scope:New("Frame")({
		Name = "BarraSuperior",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 12),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		Visible = scope:Computed(function(use: any): boolean
			local p = use(phase)
			return p == "Espera" or p == "CuentaAtras" or p == "Pausa"
		end),
		Parent = Root.Gui(),
		[Children] = {
			scope:New("UIListLayout")({
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 14),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
			Components.Label(scope, {
				LayoutOrder = 1,
				FontFace = Theme.FontBold,
				TextSize = 30,
				TextStrokeTransparency = 0.5,
				Text = scope:Computed(function(use: any): string
					local p = use(phase)
					if p == "Espera" then
						return "Esperando jugadores"
					elseif p == "CuentaAtras" then
						return `La ronda {use(round) + 1} empieza en {seconds(use)}`
					elseif p == "Pausa" then
						return `Siguiente oleada · {seconds(use)} s`
					end
					return ""
				end),
			}),
			Components.Button(scope, {
				Name = "Votar",
				LayoutOrder = 2,
				Size = UDim2.fromOffset(320, 64),
				Color = Theme.Accent,
				Text = scope:Computed(function(use: any): string
					local label = if use(phase) == "Espera" then "Empezar partida" else "Listo"
					local suffix = if use(voted) then " (votaste)" else ""
					return `{label} {use(votes)}/{use(needed)}{suffix} [Enter]`
				end),
				OnClick = function()
					local p = workspace:GetAttribute("Fase")
					if p == "Espera" then
						Remotes.Get("VoteStart"):FireServer()
					elseif p == "Pausa" then
						Remotes.Get("VoteReady"):FireServer()
					end
				end,
			}),
			Components.Button(scope, {
				Name = "Mejoras",
				LayoutOrder = 3,
				Size = UDim2.fromOffset(200, 64),
				Text = "Mejoras [M]",
				OnClick = UpgradePanel.Toggle,
			}),
		},
	})
	-- Los botones solo se ven en la espera y en la pausa.
	local bar = Root.Gui():FindFirstChild("BarraSuperior")
	if bar then
		for _, name in { "Votar", "Mejoras" } do
			local button = bar:FindFirstChild(name)
			if button then
				scope:Hydrate(button)({ Visible = showVote })
			end
		end
	end
end

return TopBar
