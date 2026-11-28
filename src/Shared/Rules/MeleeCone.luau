--!strict
-- Cono horizontal frente al jugador. Solo geometría.
-- Traducido de Assets/Scripts/Core/Data/MeleeCone.cs (Unity).

local Mathf = require(script.Parent.Parent.Util.Mathf)

local MeleeCone = {}

-- ¿Queda el punto dentro del cono? Se ignora la altura. El radio del objetivo alarga el alcance y, si el objetivo
-- ya toca al origen, cuenta como golpeado aunque esté fuera del arco (un enemigo pegado al espadachín no se escapa).
function MeleeCone.Contains(
	origin: Vector3,
	forward: Vector3,
	point: Vector3,
	range: number,
	arcDegrees: number,
	pointRadius: number?
): boolean
	local radius = pointRadius or 0
	local flatForward = Mathf.Flat(forward)
	if flatForward:Dot(flatForward) < 1e-6 then
		return false
	end

	local toPoint = Mathf.Flat(point - origin)
	local distance = toPoint.Magnitude

	if distance > range + radius then
		return false
	end
	if distance <= radius then
		return true
	end

	return Mathf.Angle(flatForward, toPoint) <= arcDegrees * 0.5
end

return MeleeCone
