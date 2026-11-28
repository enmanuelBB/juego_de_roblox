--!strict
-- Campo de flujo: para cada celda del mapa, hacia dónde caminar para llegar a la meta (el portón) por el camino más
-- corto, rodeando los obstáculos. Se calcula una vez (Dijkstra desde la meta) y cada enemigo solo lee su celda: así
-- cientos de enemigos se guían sin calcular un camino cada uno. Prototipo de la horda (fase 2); no viene de Unity
-- (allá cada enemigo usaba el NavMeshAgent).
-- Trabaja en el plano: Vector2 (X, Y) = (X, Z) del mundo, en studs.

export type Rect = { Min: Vector2, Max: Vector2 }

export type Config = {
	Min: Vector2,
	Max: Vector2,
	CellSize: number,
	Blocked: { Rect }, -- obstáculos
	Goals: { Rect }, -- la meta (distancia 0)
	Margin: number?, -- cuánto se agrandan los obstáculos (el radio del cuerpo)
}

local FlowField = {}
FlowField.__index = FlowField

export type FlowField = typeof(setmetatable(
	{} :: {
		_min: Vector2,
		_cell: number,
		_nx: number,
		_nz: number,
		_blocked: { boolean },
		_distance: { number? },
	},
	FlowField
))

local DIAGONAL = math.sqrt(2)
local NEIGHBORS = {
	{ 1, 0, 1 },
	{ -1, 0, 1 },
	{ 0, 1, 1 },
	{ 0, -1, 1 },
	{ 1, 1, DIAGONAL },
	{ 1, -1, DIAGONAL },
	{ -1, 1, DIAGONAL },
	{ -1, -1, DIAGONAL },
}

local function inside(rect: Rect, point: Vector2, margin: number): boolean
	return point.X >= rect.Min.X - margin
		and point.X <= rect.Max.X + margin
		and point.Y >= rect.Min.Y - margin
		and point.Y <= rect.Max.Y + margin
end

-- Montículo binario mínimo de (distancia, celda), para Dijkstra.
local function push(heap: { { number } }, item: { number })
	table.insert(heap, item)
	local i = #heap
	while i > 1 do
		local parent = i // 2
		if heap[parent][1] <= heap[i][1] then
			break
		end
		heap[parent], heap[i] = heap[i], heap[parent]
		i = parent
	end
end

local function pop(heap: { { number } }): { number }
	local top = heap[1]
	local last = table.remove(heap) :: { number }
	if #heap > 0 then
		heap[1] = last
		local i = 1
		while true do
			local left, right, smallest = i * 2, i * 2 + 1, i
			if left <= #heap and heap[left][1] < heap[smallest][1] then
				smallest = left
			end
			if right <= #heap and heap[right][1] < heap[smallest][1] then
				smallest = right
			end
			if smallest == i then
				break
			end
			heap[smallest], heap[i] = heap[i], heap[smallest]
			i = smallest
		end
	end
	return top
end

function FlowField.new(config: Config): FlowField
	local cell = config.CellSize
	local nx = math.ceil((config.Max.X - config.Min.X) / cell)
	local nz = math.ceil((config.Max.Y - config.Min.Y) / cell)
	local margin = config.Margin or 0

	local self = setmetatable({
		_min = config.Min,
		_cell = cell,
		_nx = nx,
		_nz = nz,
		_blocked = table.create(nx * nz, false),
		_distance = {},
	}, FlowField)

	local heap: { { number } } = {}
	for iz = 0, nz - 1 do
		for ix = 0, nx - 1 do
			local index = iz * nx + ix + 1
			local center = self:_center(ix, iz)
			for _, rect in config.Blocked do
				if inside(rect, center, margin) then
					self._blocked[index] = true
					break
				end
			end
			if not self._blocked[index] then
				for _, goal in config.Goals do
					if inside(goal, center, 0) then
						self._distance[index] = 0
						push(heap, { 0, ix, iz })
						break
					end
				end
			end
		end
	end

	while #heap > 0 do
		local item = pop(heap)
		local dist, ix, iz = item[1], item[2], item[3]
		if dist <= (self._distance[iz * nx + ix + 1] or math.huge) then
			for _, n in NEIGHBORS do
				local jx, jz = ix + n[1], iz + n[2]
				if self:_walkable(jx, jz) and self:_canStep(ix, iz, n[1], n[2]) then
					local index = jz * nx + jx + 1
					local candidate = dist + n[3]
					if candidate < (self._distance[index] or math.huge) then
						self._distance[index] = candidate
						push(heap, { candidate, jx, jz })
					end
				end
			end
		end
	end

	return self
end

function FlowField._center(self: FlowField, ix: number, iz: number): Vector2
	return Vector2.new(self._min.X + (ix + 0.5) * self._cell, self._min.Y + (iz + 0.5) * self._cell)
end

function FlowField._walkable(self: FlowField, ix: number, iz: number): boolean
	return ix >= 0
		and iz >= 0
		and ix < self._nx
		and iz < self._nz
		and not self._blocked[iz * self._nx + ix + 1]
end

-- En diagonal no se cortan esquinas de obstáculos.
function FlowField._canStep(self: FlowField, ix: number, iz: number, dx: number, dz: number): boolean
	if dx ~= 0 and dz ~= 0 then
		return self:_walkable(ix + dx, iz) and self:_walkable(ix, iz + dz)
	end
	return true
end

function FlowField._cellOf(self: FlowField, position: Vector2): (number, number)
	return math.floor((position.X - self._min.X) / self._cell),
		math.floor((position.Y - self._min.Y) / self._cell)
end

-- Distancia (en celdas) hasta la meta, o nil si el punto está fuera del mapa, en un obstáculo o no tiene camino.
function FlowField.Distance(self: FlowField, position: Vector2): number?
	local ix, iz = self:_cellOf(position)
	if not self:_walkable(ix, iz) then
		return nil
	end
	return self._distance[iz * self._nx + ix + 1]
end

-- Dirección (de largo 1) hacia la meta desde este punto; cero en la meta o si no hay camino.
function FlowField.Direction(self: FlowField, position: Vector2): Vector2
	local ix, iz = self:_cellOf(position)
	local here = self:Distance(position)
	if here == nil or here == 0 then
		return Vector2.zero
	end

	local best, bestX, bestZ = here, ix, iz
	for _, n in NEIGHBORS do
		local jx, jz = ix + n[1], iz + n[2]
		if self:_walkable(jx, jz) and self:_canStep(ix, iz, n[1], n[2]) then
			local d = self._distance[jz * self._nx + jx + 1]
			if d ~= nil and d < best then
				best, bestX, bestZ = d, jx, jz
			end
		end
	end
	if bestX == ix and bestZ == iz then
		return Vector2.zero
	end

	-- El paso de celda a celda (no hacia el centro de la vecina: eso desvía de costado en campo abierto).
	return Vector2.new(bestX - ix, bestZ - iz).Unit
end

return FlowField
