--!strict
-- Quemadura de un enemigo: daño cada cierto tiempo durante unos segundos. El tiempo se pasa desde fuera.
-- Aplicarla de nuevo renueva la duración y conserva el mayor daño por tick.
-- Traducido de Assets/Scripts/Core/Data/BurnState.cs (Unity).

local BurnState = {}
BurnState.__index = BurnState

export type BurnState = typeof(setmetatable(
	{} :: {
		_remaining: number,
		_untilNextTick: number,
		_tickSeconds: number,
		_damagePerTick: number,
	},
	BurnState
))

function BurnState.new(): BurnState
	return setmetatable(
		{ _remaining = 0, _untilNextTick = 0, _tickSeconds = 0.5, _damagePerTick = 0 },
		BurnState
	)
end

function BurnState.IsBurning(self: BurnState): boolean
	return self._remaining > 0
end

-- Segundos que le quedan a la quemadura.
function BurnState.Remaining(self: BurnState): number
	return self._remaining
end

-- Segundos entre tick y tick.
function BurnState.TickSeconds(self: BurnState): number
	return self._tickSeconds
end

-- Daño de cada tick. Sigue valiendo justo después de que la quemadura termina (hasta el próximo Apply o Clear).
function BurnState.DamagePerTick(self: BurnState): number
	return self._damagePerTick
end

function BurnState.Apply(self: BurnState, seconds: number, damagePerTick: number, tick: number)
	if seconds <= 0 or damagePerTick <= 0 or tick <= 0 then
		return
	end

	if not self:IsBurning() then
		self._remaining = seconds
		self._damagePerTick = damagePerTick
		self._tickSeconds = tick
		self._untilNextTick = tick
		return
	end

	self._remaining = math.max(self._remaining, seconds)
	self._damagePerTick = math.max(self._damagePerTick, damagePerTick)
end

-- Gasta tiempo y devuelve cuántos ticks tocan. Nunca da más ticks de los que caben en la duración.
function BurnState.Advance(self: BurnState, deltaTime: number): number
	if not self:IsBurning() or deltaTime <= 0 then
		return 0
	end

	local step = math.min(deltaTime, self._remaining)
	self._remaining -= step
	self._untilNextTick -= step

	local ticks = 0
	while self._untilNextTick <= 1e-4 do
		ticks += 1
		self._untilNextTick += self._tickSeconds
	end

	if self._remaining <= 1e-5 then
		self._remaining = 0
	end
	return ticks
end

function BurnState.Clear(self: BurnState)
	self._remaining = 0
	self._damagePerTick = 0
end

return BurnState
