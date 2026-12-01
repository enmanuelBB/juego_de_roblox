--!strict
-- Tema de la UI (fase 6): sobrio y oscuro, como pide la sección 12 del plan. Los tamaños están pensados para una
-- pantalla de 1080 de alto; Root los escala con un UIScale (en un celular apaisado, ~0,6), así que los botones miden
-- al menos 76 px para que en el celular sigan teniendo ~45.

local Theme = {}

Theme.Background = Color3.fromRGB(12, 13, 17)
Theme.Panel = Color3.fromRGB(24, 26, 33)
Theme.PanelTransparency = 0.08
Theme.Stroke = Color3.fromRGB(70, 74, 88)
Theme.Text = Color3.fromRGB(236, 238, 242)
Theme.Muted = Color3.fromRGB(150, 155, 168)
Theme.Gold = Color3.fromRGB(255, 196, 77)
Theme.Accent = Color3.fromRGB(196, 52, 60)
Theme.Button = Color3.fromRGB(44, 48, 60)
Theme.ButtonHover = Color3.fromRGB(60, 66, 82)
Theme.Disabled = Color3.fromRGB(34, 36, 44)
Theme.DisabledText = Color3.fromRGB(96, 100, 112)

Theme.Font = Font.fromEnum(Enum.Font.GothamMedium)
Theme.FontBold = Font.fromEnum(Enum.Font.GothamBold)

Theme.TextSize = 26
Theme.TitleSize = 40
Theme.SmallSize = 20
Theme.Padding = 18
Theme.Corner = UDim.new(0, 10)
Theme.ButtonHeight = 76

-- Mayúsculas en español: string.upper solo cambia las letras ASCII, así que la ñ y las vocales con tilde se pasan a
-- mano ("Daño" → "DAÑO").
local ACCENTS: { [string]: string } = {
	["á"] = "Á",
	["é"] = "É",
	["í"] = "Í",
	["ó"] = "Ó",
	["ú"] = "Ú",
	["ü"] = "Ü",
	["ñ"] = "Ñ",
}

function Theme.Upper(text: string): string
	local upper = string.upper(text)
	for lower, capital in ACCENTS do
		upper = upper:gsub(lower, capital)
	end
	return upper
end

return Theme
