--!strict
-- Rayo contra esfera. Nuevo en Roblox (no viene de Unity): los enemigos son posiciones sin piezas (fase 2), así que
-- ni el cliente ni el servidor pueden hacer un raycast normal contra ellos. Lo usan el cliente (a qué enemigo apunta)
-- y HitValidation en el servidor (si el impacto que dice el cliente es creíble).

local Mathf = require(script.Parent.Parent.Util.Mathf)

local RaySphere = {}

-- Distancia a lo largo de `direction` hasta el primer punto de la esfera. 0 si el origen ya está adentro; nil si no
-- la toca, si queda detrás o si la dirección es cero. La dirección no necesita venir normalizada.
function RaySphere.Cast(origin: Vector3, direction: Vector3, center: Vector3, radius: number): number?
	local dir = Mathf.Normalize(direction)
	if dir.Magnitude < 0.5 then
		return nil
	end

	local toCenter = center - origin
	local c = toCenter:Dot(toCenter) - radius * radius
	if c <= 0 then
		return 0
	end

	local along = toCenter:Dot(dir)
	if along <= 0 then
		return nil
	end

	local discriminant = along * along - c
	if discriminant < 0 then
		return nil
	end
	return along - math.sqrt(discriminant)
end

return RaySphere
