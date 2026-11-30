--!strict
-- Cuentas de los proyectiles de los enemigos (el Lanzador y el jefe Tirador): viajan en línea recta hacia donde estará
-- su objetivo y lo dañan al tocarlo; se pueden esquivar.
-- Traducido de Assets/Scripts/Gameplay/Enemies/EnemyProjectile.cs (Unity). En Roblox los mueve el servidor y cada
-- cliente los dibuja con la misma cuenta (fase 4, opción 1 del diseño).

local Mathf = require(script.Parent.Parent.Util.Mathf)

local ProjectileMath = {}

ProjectileMath.Lifetime = 6 -- segundos

-- Radio con que toca: medio tamaño más 0,1 (en las unidades del tamaño).
function ProjectileMath.HitRadius(size: number): number
	return size * 0.5 + 0.1
end

-- Velocidad al lanzar: hacia `aim`, adelantándose a donde estará el objetivo si se mueve (solo en horizontal), como
-- EnemyProjectile.Launch. Vector3.zero si no hay dirección.
function ProjectileMath.Launch(origin: Vector3, aim: Vector3, targetVelocity: Vector3, speed: number): Vector3
	local point = aim
	if speed > 0.1 then
		point += Mathf.Flat(targetVelocity) * ((aim - origin).Magnitude / speed)
	end
	return Mathf.Normalize(point - origin) * speed
end

-- Toca si el punto más cercano del objetivo está dentro de su radio.
function ProjectileMath.Hits(position: Vector3, radius: number, targetPoint: Vector3): boolean
	return (targetPoint - position).Magnitude <= radius
end

-- Punto de una caja alineada con los ejes más cercano a `point` (el portón).
function ProjectileMath.ClosestPointOnBox(point: Vector3, center: Vector3, size: Vector3): Vector3
	local half = size / 2
	return Vector3.new(
		math.clamp(point.X, center.X - half.X, center.X + half.X),
		math.clamp(point.Y, center.Y - half.Y, center.Y + half.Y),
		math.clamp(point.Z, center.Z - half.Z, center.Z + half.Z)
	)
end

return ProjectileMath
