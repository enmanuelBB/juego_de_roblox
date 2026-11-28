--!strict
-- Efecto con duración (niebla, definitiva). El tiempo actual se pasa desde fuera para poder probarlo.
-- Traducido de Assets/Scripts/Core/Data/TimedEffect.cs (Unity).

local TimedEffect = {}
TimedEffect.__index = TimedEffect

export type TimedEffect = typeof(setmetatable(
	{} :: {
		_endsAt: number,
		_running: boolean,
	},
	TimedEffect
))

function TimedEffect.new(): TimedEffect
	return setmetatable({ _endsAt = 0, _running = false }, TimedEffect)
end

-- Verdadero mientras no haya llegado el momento de terminar.
function TimedEffect.IsActive(self: TimedEffect, now: number): boolean
	return self._running and now < self._endsAt
end

function TimedEffect.Remaining(self: TimedEffect, now: number): number
	return if self:IsActive(now) then self._endsAt - now else 0
end

function TimedEffect.Start(self: TimedEffect, now: number, duration: number)
	self._endsAt = now + math.max(0, duration)
	self._running = true
end

-- Devuelve true UNA sola vez cuando el efecto acaba por tiempo (para limpiar lo que activó).
-- Si no estaba corriendo o aún dura, devuelve false.
function TimedEffect.TryFinish(self: TimedEffect, now: number): boolean
	if not self._running or now < self._endsAt then
		return false
	end

	self._running = false
	return true
end

-- Corta el efecto sin esperar a que acabe.
function TimedEffect.Cancel(self: TimedEffect)
	self._running = false
end

return TimedEffect
