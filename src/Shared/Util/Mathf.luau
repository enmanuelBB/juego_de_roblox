--!strict
-- Funciones que imitan a Mathf y Vector3 de Unity donde Luau se comporta distinto, para que las reglas traducidas
-- den los mismos números que en Unity.

local Mathf = {}

-- Tolerancia para comparar relojes: Unity usa float (32 bits) y Luau double (64 bits), así que sumar 0,1 diez veces
-- da 1,0000001 en Unity y 0,9999999999999999 en Luau. Con esta tolerancia el tick cae en el mismo paso que en Unity.
Mathf.TimeEpsilon = 1e-6

-- Como Mathf.RoundToInt de Unity: en el medio exacto redondea al par más cercano (2,5 → 2; 3,5 → 4).
-- math.round de Luau redondea el medio hacia afuera (2,5 → 3), por eso no se usa.
function Mathf.RoundToInt(value: number): number
	local floor = math.floor(value)
	local diff = value - floor
	if diff > 0.5 then
		return floor + 1
	elseif diff < 0.5 then
		return floor
	end
	return if floor % 2 == 0 then floor else floor + 1
end

function Mathf.Clamp01(value: number): number
	return math.clamp(value, 0, 1)
end

-- Como Mathf.Approximately de Unity: iguales salvo una diferencia mínima (relativa al tamaño de los números).
function Mathf.Approximately(a: number, b: number): boolean
	return math.abs(b - a) < math.max(1e-6 * math.max(math.abs(a), math.abs(b)), 1.1e-44)
end

-- Como Mathf.MoveTowards de Unity: acerca `current` a `target` sin moverse más de `maxDelta` ni pasarse.
function Mathf.MoveTowards(current: number, target: number, maxDelta: number): number
	if math.abs(target - current) <= maxDelta then
		return target
	end
	return current + math.sign(target - current) * maxDelta
end

-- Como Mathf.Lerp de Unity: `t` se limita entre 0 y 1.
function Mathf.Lerp(a: number, b: number, t: number): number
	return a + (b - a) * Mathf.Clamp01(t)
end

-- Como Vector3.normalized de Unity: un vector casi cero da cero (Vector3.Unit de Roblox daría NaN).
function Mathf.Normalize(v: Vector3): Vector3
	local magnitude = v.Magnitude
	return if magnitude > 1e-5 then v / magnitude else Vector3.zero
end

-- Como Vector3.Angle de Unity: ángulo en grados entre dos vectores (0 a 180). Con un vector cero, 0.
function Mathf.Angle(from: Vector3, to: Vector3): number
	local denominator = math.sqrt(from:Dot(from) * to:Dot(to))
	if denominator < 1e-15 then
		return 0
	end
	local dot = math.clamp(from:Dot(to) / denominator, -1, 1)
	return math.deg(math.acos(dot))
end

-- El vector sin su altura (y = 0).
function Mathf.Flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

return Mathf
