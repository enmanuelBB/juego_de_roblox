--!strict
-- Drenaje de vida de la armadura Berserker: convierte "X% de la vida máxima por segundo" en puntos enteros, guardando
-- el resto para no perder ni duplicar puntos con pasos de tiempo pequeños. Nunca deja menos de 1 de vida.
-- Traducido de Assets/Scripts/Core/Data/BerserkDrain.cs (Unity).

local BerserkDrain = {}
BerserkDrain.__index = BerserkDrain

export type BerserkDrain = typeof(setmetatable(
	{} :: {
		_carry: number,
	},
	BerserkDrain
))

function BerserkDrain.new(): BerserkDrain
	return setmetatable({ _carry = 0 }, BerserkDrain)
end

-- Puntos enteros que toca perder tras este paso de tiempo.
function BerserkDrain.Advance(
	self: BerserkDrain,
	deltaTime: number,
	maxHealth: number,
	fractionPerSecond: number
): number
	if deltaTime <= 0 or maxHealth <= 0 or fractionPerSecond <= 0 then
		return 0
	end

	self._carry += maxHealth * fractionPerSecond * deltaTime
	local whole = math.floor(self._carry + 1e-4)
	self._carry -= whole
	return whole
end

function BerserkDrain.Reset(self: BerserkDrain)
	self._carry = 0
end

-- Limita lo que se pierde para que la vida nunca baje de 1.
function BerserkDrain.Allowed(current: number, toLose: number): number
	return math.clamp(toLose, 0, math.max(0, current - 1))
end

-- Verdadero cuando la vida llegó a 1 o menos: la armadura se apaga sola.
function BerserkDrain.ShouldStop(current: number): boolean
	return current <= 1
end

return BerserkDrain
