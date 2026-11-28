--!strict
-- Números en texto como los mostraba Unity en español: "0.#" (hasta un decimal, sin ceros de más) y "0.0" (decimales
-- fijos), con coma decimal. El medio redondea hacia afuera (como el formato de números de C#).
-- Cuando el juego tenga varios idiomas, el separador saldrá del idioma del jugador.

local Format = {}

Format.DecimalSeparator = ","

-- Redondea hacia afuera en el medio. La pequeña tolerancia corrige que 1,45 en binario valga 1,4499999...
local function roundAway(value: number, decimals: number): number
	local scale = 10 ^ decimals
	local scaled = math.floor(math.abs(value) * scale + 0.5 + 1e-9)
	return math.sign(value) * scaled / scale
end

-- Con exactamente `decimals` decimales ("0.0" es Fixed(x, 1)).
function Format.Fixed(value: number, decimals: number): string
	local text = string.format(`%.{decimals}f`, roundAway(value, decimals))
	return (text:gsub("%.", Format.DecimalSeparator))
end

-- Hasta `maxDecimals` decimales (1 por defecto), sin ceros de más ("0.#").
function Format.Short(value: number, maxDecimals: number?): string
	local text = Format.Fixed(value, maxDecimals or 1)
	if text:find(Format.DecimalSeparator, 1, true) then
		text = text:gsub("0+$", "")
		text = text:gsub("%" .. Format.DecimalSeparator .. "$", "")
	end
	return text
end

return Format
