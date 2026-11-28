--!strict
-- Elige objetivos por cercanía. Solo geometría.
-- Traducido de Assets/Scripts/Core/Data/TargetPicker.cs (Unity).
-- En Luau los índices empiezan en 1 (en C#, en 0) y "ninguno" es nil (en C#, -1).

local TargetPicker = {}

local function flatDistanceSqr(origin: Vector3, point: Vector3): number
	local dx = point.X - origin.X
	local dz = point.Z - origin.Z
	return dx * dx + dz * dz
end

-- Plan de una salva de disparos: los índices de los objetivos en orden, uno distinto por disparo del más cercano al
-- más lejano (los que están al alcance); si hay menos objetivos que disparos, los que sobran repiten el más cercano.
-- Vacío si no hay ninguno al alcance o no hay disparos. En un empate gana el orden de la lista.
function TargetPicker.PlanShots(
	origin: Vector3,
	candidates: { Vector3 }?,
	maxRange: number,
	shots: number
): { number }
	local plan: { number } = {}
	if shots <= 0 or candidates == nil then
		return plan
	end

	local limit = maxRange * maxRange + 1e-6
	local inRange: { number } = {}
	local sqr: { number } = {}
	for i, candidate in candidates do
		sqr[i] = flatDistanceSqr(origin, candidate)
		if sqr[i] <= limit then
			table.insert(inRange, i)
		end
	end

	if #inRange == 0 then
		return plan
	end

	table.sort(inRange, function(a, b)
		if sqr[a] ~= sqr[b] then
			return sqr[a] < sqr[b]
		end
		return a < b
	end)
	for shot = 1, shots do
		table.insert(plan, if shot <= #inRange then inRange[shot] else inRange[1])
	end
	return plan
end

-- Índice del candidato más cercano (distancia horizontal) dentro del alcance, o nil. En un empate gana el primero.
function TargetPicker.NearestIndex(origin: Vector3, candidates: { Vector3 }?, maxRange: number): number?
	if candidates == nil then
		return nil
	end

	local limit = maxRange * maxRange
	local bestSq = math.huge
	local best: number? = nil
	for i, candidate in candidates do
		local sq = flatDistanceSqr(origin, candidate)
		if sq <= limit + 1e-6 and sq < bestSq then
			best = i
			bestSq = sq
		end
	end
	return best
end

return TargetPicker
