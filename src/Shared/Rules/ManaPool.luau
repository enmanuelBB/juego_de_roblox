--!strict
-- Reserva de maná que se regenera con el tiempo. El reloj lo mueve quien la usa.
-- Traducido de Assets/Scripts/Core/Data/ManaPool.cs (Unity).

local ManaPool = {}
ManaPool.__index = ManaPool

export type ManaPool = typeof(setmetatable(
	{} :: {
		_max: number,
		_current: number,
		_regenPerSecond: number,
	},
	ManaPool
))

function ManaPool.new(max: number, regenPerSecond: number): ManaPool
	return setmetatable({ _max = max, _current = max, _regenPerSecond = regenPerSecond }, ManaPool)
end

function ManaPool.Max(self: ManaPool): number
	return self._max
end

function ManaPool.Current(self: ManaPool): number
	return self._current
end

function ManaPool.RegenPerSecond(self: ManaPool): number
	return self._regenPerSecond
end

-- Cambia el máximo y la regeneración (por ejemplo al subir un nivel de mejora).
function ManaPool.Configure(self: ManaPool, max: number, regenPerSecond: number)
	self._max = max
	self._regenPerSecond = regenPerSecond
	self._current = math.min(self._current, self._max)
end

function ManaPool.Refill(self: ManaPool)
	self._current = self._max
end

-- Suma maná sin pasar del máximo (Absorción). Los valores negativos se ignoran.
function ManaPool.Gain(self: ManaPool, amount: number)
	self._current = math.min(self._max, self._current + math.max(0, amount))
end

function ManaPool.Tick(self: ManaPool, deltaTime: number)
	self._current = math.min(self._max, self._current + self._regenPerSecond * deltaTime)
end

-- Gasta el maná si alcanza. Devuelve false (sin gastar nada) si no.
function ManaPool.TrySpend(self: ManaPool, cost: number): boolean
	if self._current + 0.0001 < cost then
		return false
	end
	self._current = math.max(0, self._current - cost)
	return true
end

return ManaPool
