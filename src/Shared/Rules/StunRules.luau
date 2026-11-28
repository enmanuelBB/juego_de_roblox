--!strict
-- Reglas del aturdimiento. El azar y el tiempo se pasan desde fuera para poder probarlos.
-- Traducido de Assets/Scripts/Core/Data/StunRules.cs (Unity), que también define StunTimer.

local StunRules = {}

-- Verdadero si el dado (0 a 1) cae dentro de la probabilidad. Probabilidad 0 nunca aturde.
function StunRules.Roll(chance: number, roll01: number): boolean
	return roll01 < chance
end

-- Cuánto tiempo sigue aturdido un enemigo. Un aturdimiento nuevo nunca acorta el actual.
local StunTimer = {}
StunTimer.__index = StunTimer

export type StunTimer = typeof(setmetatable(
	{} :: {
		_until: number,
	},
	StunTimer
))

function StunTimer.new(): StunTimer
	return setmetatable({ _until = 0 }, StunTimer)
end

function StunTimer.IsStunned(self: StunTimer, now: number): boolean
	return now < self._until
end

function StunTimer.Apply(self: StunTimer, now: number, seconds: number)
	if seconds <= 0 then
		return
	end
	self._until = math.max(self._until, now + seconds)
end

function StunTimer.Clear(self: StunTimer)
	self._until = 0
end

StunRules.StunTimer = StunTimer

return StunRules
