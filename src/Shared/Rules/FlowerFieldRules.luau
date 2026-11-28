--!strict
-- Reglas del campo de flores de la maga. Todo se mide en horizontal: la altura no cuenta.
-- Traducido de Assets/Scripts/Core/Data/FlowerFieldRules.cs (Unity), que también define HealOverTime.

local Mathf = require(script.Parent.Parent.Util.Mathf)

local FlowerFieldRules = {}

-- Deja el punto donde está si queda a `range` metros o menos del origen; si no, lo acerca hasta el límite
-- (misma dirección y altura).
function FlowerFieldRules.ClampPoint(origin: Vector3, point: Vector3, range: number): Vector3
	local flat = Mathf.Flat(point - origin)
	if flat.Magnitude <= range then
		return point
	end

	local limited = origin + Mathf.Normalize(flat) * range
	return Vector3.new(limited.X, point.Y, limited.Z)
end

-- Si el punto está dentro del círculo (el margen suma al radio: sirve para el tamaño del cuerpo de un enemigo).
function FlowerFieldRules.Contains(center: Vector3, radius: number, point: Vector3, margin: number?): boolean
	local dx = point.X - center.X
	local dz = point.Z - center.Z
	return math.sqrt(dx * dx + dz * dz) <= radius + (margin or 0)
end

-- Cura por tiempo en números enteros: lo que no alcanza a ser 1 punto en un tick se acumula para el siguiente.
local HealOverTime = {}
HealOverTime.__index = HealOverTime

export type HealOverTime = typeof(setmetatable(
	{} :: {
		_carry: number,
	},
	HealOverTime
))

function HealOverTime.new(): HealOverTime
	return setmetatable({ _carry = 0 }, HealOverTime)
end

-- Puntos de vida (enteros) que toca curar en este tick. `fractionPerSecond` es fracción de la vida máxima.
function HealOverTime.Add(
	self: HealOverTime,
	maxHealth: number,
	fractionPerSecond: number,
	deltaTime: number
): number
	self._carry += maxHealth * fractionPerSecond * deltaTime

	local whole = math.floor(self._carry + 1e-4)
	self._carry -= whole
	return math.max(0, whole)
end

function HealOverTime.Reset(self: HealOverTime)
	self._carry = 0
end

FlowerFieldRules.HealOverTime = HealOverTime

return FlowerFieldRules
