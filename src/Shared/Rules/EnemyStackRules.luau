--!strict
-- Apilado de enemigos estilo Megabonk: el que se superpone en planta con otro que ya está debajo se sube encima.
-- Lo aplica el servidor en cada paso a los enemigos amontonados.
-- Traducido de Assets/Scripts/Core/Data/EnemyStackRules.cs (Unity). Los enemigos se numeran desde 1 y "nadie lo
-- bloquea" es nil (en C#, -1).

local Mathf = require(script.Parent.Parent.Util.Mathf)

-- Un enemigo visto desde arriba, para decidir quién se sube encima de quién.
export type StackBody = {
	Position: Vector2, -- posición en planta (x, z)
	Radius: number,
	Height: number, -- alto del cuerpo: lo que suma a la torre quien se sube encima
	Lift: number, -- altura de apoyo actual (0 = en el suelo)
	Priority: number, -- a igual altura, el de menor prioridad queda abajo (se usa la distancia a su objetivo)
	CanClimb: boolean,
	CanSupport: boolean,
}

local EnemyStackRules = {}

-- Arreglo reutilizado para no crear basura en cada paso.
local order: { number } = {}

-- ¿Va debajo de `other`? Primero el que está más abajo; a igual altura, el de menor prioridad.
local function below(body: StackBody, other: StackBody): boolean
	if not Mathf.Approximately(body.Lift, other.Lift) then
		return body.Lift < other.Lift
	end
	return body.Priority < other.Priority
end

-- Altura de apoyo que le toca a cada enemigo, en `result`. Se procesan de abajo hacia arriba (altura actual y, a
-- igualdad, prioridad), y cada uno se apoya en la parte de arriba del más alto ya procesado con el que se superpone,
-- sin apoyar los pies por encima de `maxLift`.
-- overlapFactor: se superponen si la distancia en planta es menor que esto x la suma de los radios.
-- count: usar solo los primeros `count` (para reutilizar arreglos sin crear basura). Por defecto, todos.
-- blockedBy: si se pasa, guarda para cada uno el enemigo que no lo deja subir más por el tope (o nil): hay que
-- correrlo de lado, lejos de ese, para que el montón se ensanche.
function EnemyStackRules.TargetLifts(
	bodies: { StackBody },
	overlapFactor: number,
	maxLift: number,
	result: { number },
	count: number?,
	blockedBy: { number? }?
)
	local n = count or #bodies

	-- Inserción: entre pasos el orden casi no cambia, así que sale casi lineal.
	for i = 1, n do
		local j = i - 1
		while j >= 1 and below(bodies[i], bodies[order[j]]) do
			order[j + 1] = order[j]
			j -= 1
		end
		order[j + 1] = i
	end

	for k = 1, n do
		local i = order[k]
		local body = bodies[i]
		local lift = 0
		local blocker: number? = nil
		local blockerTop = 0

		if body.CanClimb then
			for p = 1, k - 1 do
				local s = order[p]
				local support = bodies[s]
				if support.CanSupport then
					local reach = overlapFactor * (body.Radius + support.Radius)
					local offset = body.Position - support.Position
					if offset:Dot(offset) < reach * reach then
						local top = result[s] + support.Height
						if top <= maxLift + 1e-4 then
							lift = math.max(lift, top)
						elseif blocker == nil or top > blockerTop then
							blocker = s
							blockerTop = top
						end
					end
				end
			end
		end

		result[i] = lift
		if blockedBy then
			blockedBy[i] = blocker
		end
	end
end

-- Acerca la altura actual a la buscada: sube a `upSpeed` y cae a `downSpeed` m/s.
function EnemyStackRules.Step(
	current: number,
	target: number,
	deltaTime: number,
	upSpeed: number,
	downSpeed: number
): number
	local speed = if target > current then upSpeed else downSpeed
	return Mathf.MoveTowards(current, target, speed * deltaTime)
end

return EnemyStackRules
