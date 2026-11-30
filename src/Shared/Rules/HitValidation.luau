--!strict
-- El servidor revisa el impacto que dice el cliente (fase 3, opción 1 del diseño: el cliente dice a quién le dio y el
-- servidor lo revisa). Nuevo en Roblox, no viene de Unity. Todo en studs.
-- No decide la línea de visión (las paredes): eso es un raycast del servidor contra el mapa, aparte.

local RaySphere = require(script.Parent.RaySphere)

local HitValidation = {}

-- Studs que el origen que manda el cliente puede estar de la cabeza del personaje en el servidor (el personaje se
-- mueve en el cliente antes que en el servidor).
HitValidation.MaxOriginOffset = 8
-- Studs extra de radio y de alcance por el retraso: el cliente dibuja a los enemigos 100-150 ms atrasados.
HitValidation.LagMargin = 4

export type Input = {
	Origin: Vector3,
	Direction: Vector3,
	Head: Vector3,
	Target: Vector3,
	Radius: number,
	Range: number,
}

local function isFinite(v: Vector3): boolean
	for _, n in { v.X, v.Y, v.Z } do
		if n ~= n or n == math.huge or n == -math.huge then
			return false
		end
	end
	return true
end

-- true, o false y el motivo: "origen", "direccion", "alcance" o "apunte".
function HitValidation.Check(input: Input): (boolean, string?)
	if
		not isFinite(input.Origin)
		or (input.Origin - input.Head).Magnitude > HitValidation.MaxOriginOffset
	then
		return false, "origen"
	end
	if not isFinite(input.Direction) or input.Direction.Magnitude < 1e-6 then
		return false, "direccion"
	end
	if (input.Target - input.Origin).Magnitude > input.Range + HitValidation.LagMargin + input.Radius then
		return false, "alcance"
	end
	if
		RaySphere.Cast(input.Origin, input.Direction, input.Target, input.Radius + HitValidation.LagMargin)
		== nil
	then
		return false, "apunte"
	end
	return true
end

-- Cuánto avanza el rayo de la cámara hasta quedar a la altura de la cabeza (0 si la cabeza no queda delante). El
-- cliente apunta desde ahí: en tercera persona lo que hay entre la cámara y el personaje está detrás de él.
function HitValidation.AimStartDistance(rayOrigin: Vector3, rayDirection: Vector3, head: Vector3): number
	return math.max(0, (head - rayOrigin):Dot(rayDirection))
end

return HitValidation
