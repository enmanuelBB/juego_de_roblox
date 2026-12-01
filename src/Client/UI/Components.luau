--!strict
-- Componentes chicos de la UI con Fusion 0.3 (fase 6): panel, etiqueta y botón con el tema. Cada uno recibe el scope
-- de Fusion y una tabla de propiedades; lo que no se usa aquí pasa tal cual a la instancia.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fusion = require(ReplicatedStorage.Packages.Fusion)
local Theme = require(script.Parent.Theme)

local Children = Fusion.Children
local OnEvent = Fusion.OnEvent

local Components = {}

type Props = { [any]: any }

local function merge(base: Props, extra: Props): Props
	local out = table.clone(base)
	for key, value in extra do
		out[key] = value
	end
	return out
end

-- Un panel con fondo, borde fino y esquinas redondeadas.
function Components.Panel(scope: any, props: Props): any
	local children = props[Children] or {}
	local own = table.clone(props)
	own[Children] = nil
	return scope:New("Frame")(merge({
		BackgroundColor3 = Theme.Panel,
		BackgroundTransparency = Theme.PanelTransparency,
		BorderSizePixel = 0,
		[Children] = {
			scope:New("UICorner")({ CornerRadius = Theme.Corner }),
			scope:New("UIStroke")({ Color = Theme.Stroke, Thickness = 1, Transparency = 0.3 }),
			scope:New("UIPadding")({
				PaddingTop = UDim.new(0, Theme.Padding),
				PaddingBottom = UDim.new(0, Theme.Padding),
				PaddingLeft = UDim.new(0, Theme.Padding),
				PaddingRight = UDim.new(0, Theme.Padding),
			}),
			children,
		},
	}, own))
end

function Components.Label(scope: any, props: Props): any
	return scope:New("TextLabel")(merge({
		BackgroundTransparency = 1,
		FontFace = Theme.Font,
		TextColor3 = Theme.Text,
		TextSize = Theme.TextSize,
		AutomaticSize = Enum.AutomaticSize.XY,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, props))
end

export type ButtonProps = {
	Text: any, -- string o estado de Fusion
	Enabled: any?, -- boolean o estado de Fusion (true por defecto)
	OnClick: () -> (),
	Size: UDim2?,
	Position: UDim2?,
	AnchorPoint: Vector2?,
	LayoutOrder: number?,
	Name: string?,
	Color: Color3?,
	TextColor: Color3?, -- color del texto habilitado (por defecto, el del tema)
}

-- Un botón que se puede elegir con el mando (Selectable). Deshabilitado: gris y no hace nada.
function Components.Button(scope: any, props: ButtonProps): any
	local enabled = props.Enabled
	if enabled == nil then
		enabled = true
	end
	local hovered = scope:Value(false)
	local isEnabled = scope:Computed(function(use: any): boolean
		return use(enabled) == true
	end)
	local buttonProps: any = {
		Name = props.Name or "Boton",
		Size = props.Size or UDim2.new(1, 0, 0, Theme.ButtonHeight),
		LayoutOrder = props.LayoutOrder or 0,
		Position = props.Position or UDim2.new(),
		AnchorPoint = props.AnchorPoint or Vector2.zero,
		AutoButtonColor = false,
		Selectable = isEnabled,
		Text = props.Text,
		FontFace = Theme.FontBold,
		TextSize = Theme.TextSize,
		TextColor3 = scope:Computed(function(use: any): Color3
			return if use(isEnabled) then (props.TextColor or Theme.Text) else Theme.DisabledText
		end),
		BackgroundColor3 = scope:Computed(function(use: any): Color3
			if not use(isEnabled) then
				return Theme.Disabled
			end
			return if use(hovered) then Theme.ButtonHover else (props.Color or Theme.Button)
		end),
		BorderSizePixel = 0,
		[OnEvent("MouseEnter")] = function()
			hovered:set(true)
		end,
		[OnEvent("MouseLeave")] = function()
			hovered:set(false)
		end,
		[OnEvent("SelectionGained")] = function()
			hovered:set(true)
		end,
		[OnEvent("SelectionLost")] = function()
			hovered:set(false)
		end,
		[OnEvent("Activated")] = function()
			if Fusion.peek(isEnabled) then
				props.OnClick()
			end
		end,
	}
	buttonProps[Children] = { scope:New("UICorner")({ CornerRadius = Theme.Corner }) }
	return scope:New("TextButton")(buttonProps)
end

return Components
