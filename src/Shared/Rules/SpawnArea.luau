--!strict
-- Zona rectangular donde aparecen los enemigos: dado el centro y el tamaño (x, z) y dos números entre 0 y 1, devuelve
-- un punto dentro del rectángulo. Quien la usa le pasa números al azar.
-- Traducido de Assets/Scripts/Core/Data/SpawnArea.cs (Unity).

local Mathf = require(script.Parent.Parent.Util.Mathf)

local SpawnArea = {}

-- center: centro del rectángulo en el plano (x, z).
-- size: ancho (x) y largo (z); un tamaño negativo cuenta como su valor absoluto.
-- u: 0 = borde izquierdo, 1 = borde derecho (se limita a 0 y 1).
-- v: 0 = borde cercano, 1 = borde lejano (se limita a 0 y 1).
function SpawnArea.PointIn(center: Vector2, size: Vector2, u: number, v: number): Vector2
	local width = math.abs(size.X)
	local depth = math.abs(size.Y)
	return Vector2.new(
		center.X + (Mathf.Clamp01(u) - 0.5) * width,
		center.Y + (Mathf.Clamp01(v) - 0.5) * depth
	)
end

return SpawnArea
