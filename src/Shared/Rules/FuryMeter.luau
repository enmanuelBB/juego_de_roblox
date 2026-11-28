--!strict
-- Barra de Furia del espadachín: se carga con sus golpes y, llena, el siguiente golpe sale potenciado.
-- Un medidor de máximo 0 (personajes sin Furia) nunca está lleno ni acumula nada.
-- Traducido de Assets/Scripts/Core/Data/FuryMeter.cs (Unity).

local FuryMeter = {}
FuryMeter.__index = FuryMeter

export type FuryMeter = typeof(setmetatable(
	{} :: {
		_max: number,
		_current: number,
	},
	FuryMeter
))

function FuryMeter.new(max: number): FuryMeter
	return setmetatable({ _max = math.max(0, max), _current = 0 }, FuryMeter)
end

function FuryMeter.Max(self: FuryMeter): number
	return self._max
end

function FuryMeter.Current(self: FuryMeter): number
	return self._current
end

function FuryMeter.Fraction(self: FuryMeter): number
	return if self._max > 0 then self._current / self._max else 0
end

function FuryMeter.IsFull(self: FuryMeter): boolean
	return self._max > 0 and self._current >= self._max
end

-- Suma Furia sin pasar del máximo. Las cantidades ≤ 0 se ignoran.
function FuryMeter.Add(self: FuryMeter, amount: number)
	if amount <= 0 then
		return
	end
	self._current = math.min(self._max, self._current + amount)
end

-- Si está llena la vacía (o la deja en `refill`, el Eco de furia) y devuelve true; si no, no hace nada y devuelve false.
function FuryMeter.TryConsume(self: FuryMeter, refill: number?): boolean
	if not self:IsFull() then
		return false
	end

	self._current = math.clamp(refill or 0, 0, self._max)
	return true
end

function FuryMeter.Reset(self: FuryMeter)
	self._current = 0
end

-- Furia que da un golpe: perEnemy por enemigo golpeado, sin pasar de maxPerSwing. Sin enemigos, 0.
function FuryMeter.GainForHits(enemiesHit: number, perEnemy: number, maxPerSwing: number): number
	if enemiesHit <= 0 or perEnemy <= 0 then
		return 0
	end
	return math.min(enemiesHit * perEnemy, maxPerSwing)
end

return FuryMeter
