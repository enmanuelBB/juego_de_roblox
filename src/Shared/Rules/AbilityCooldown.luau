--!strict
-- Enfriamiento de una habilidad. El tiempo actual se pasa desde fuera para poder probarlo.
-- Traducido de Assets/Scripts/Core/Data/AbilityCooldown.cs (Unity).

local AbilityCooldown = {}
AbilityCooldown.__index = AbilityCooldown

export type AbilityCooldown = typeof(setmetatable(
	{} :: {
		_readyAt: number,
	},
	AbilityCooldown
))

function AbilityCooldown.new(): AbilityCooldown
	return setmetatable({ _readyAt = 0 }, AbilityCooldown)
end

function AbilityCooldown.IsReady(self: AbilityCooldown, now: number): boolean
	return now >= self._readyAt
end

function AbilityCooldown.Remaining(self: AbilityCooldown, now: number): number
	return math.max(0, self._readyAt - now)
end

function AbilityCooldown.Start(self: AbilityCooldown, now: number, duration: number)
	self._readyAt = now + duration
end

function AbilityCooldown.Reset(self: AbilityCooldown)
	self._readyAt = 0
end

return AbilityCooldown
