--!strict
-- Cómo sale una manada: en filas de frente al portón, cada una con un ancho al azar, separados `spacing` metros y
-- todo centrado en el punto de la manada (cada fila centrada por su cuenta).
-- Traducido de Assets/Scripts/Core/Data/PackFormation.cs (Unity). El primer enemigo de la manada es el 1.

local PackFormation = {}

-- Cuántos enemigos lleva cada fila: `rows` filas de `min` a `max` (al azar con `random01`), sin pasar de los `left`
-- que quedan en la oleada.
function PackFormation.RowWidths(
	rows: number,
	min: number,
	max: number,
	left: number,
	random01: () -> number
): { number }
	rows = math.max(1, rows)
	min = math.max(1, min)
	max = math.max(min, max)

	local widths: { number } = {}
	for _ = 1, rows do
		if left <= 0 then
			break
		end
		local width = math.min(max, min + math.floor(random01() * (max - min + 1)))
		width = math.min(width, left)
		table.insert(widths, width)
		left -= width
	end
	return widths
end

-- Posición del enemigo `index` (desde 1) de la manada, relativa a su centro: X = de lado (derecha positiva),
-- Y = hacia atrás (la primera fila es la más cercana al portón).
function PackFormation.Slot(index: number, rowWidths: { number }, spacing: number): Vector2
	local position = index - 1 -- la cuenta de C#, desde 0
	local row = 1
	while row < #rowWidths and position >= rowWidths[row] do
		position -= rowWidths[row]
		row += 1
	end
	return Vector2.new(
		(position - (rowWidths[row] - 1) * 0.5) * spacing,
		((row - 1) - (#rowWidths - 1) * 0.5) * spacing
	)
end

return PackFormation
