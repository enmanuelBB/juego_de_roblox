--!strict
-- Ralentizaciones que se pisan: mientras una dura, solo la reemplaza (y la renueva) otra igual o más fuerte.
-- Traducido de Assets/Scripts/Core/Data/SlowRules.cs (Unity).

local SlowRules = {}

local EPSILON = 1e-4

-- Multiplicador de velocidad que deja una ralentización: quita `fraction` (0,6 = va al 40%), nunca por debajo del 10%.
local function multiplierFor(fraction: number): number
	return math.clamp(1 - fraction, 0.1, 1)
end

-- activeMultiplier: multiplicador de velocidad actual (0,4 = va al 40%).
-- active: si esa ralentización sigue vigente.
-- newFraction: fracción que quita la nueva (0,6 = -60%).
function SlowRules.ShouldReplace(activeMultiplier: number, active: boolean, newFraction: number): boolean
	return not active or multiplierFor(newFraction) <= activeMultiplier + EPSILON
end

-- Cuándo termina la ralentización tras aplicar la nueva (solo se llama si ShouldReplace). Una igual a la vigente la
-- renueva sin acortarla (el 40% del campo no corta los 3 s de la Escarcha); una más fuerte manda con su propia duración.
function SlowRules.EndTime(
	activeMultiplier: number,
	active: boolean,
	activeUntil: number,
	newFraction: number,
	now: number,
	seconds: number
): number
	local same = active and math.abs(multiplierFor(newFraction) - activeMultiplier) <= EPSILON
	return if same then math.max(activeUntil, now + seconds) else now + seconds
end

return SlowRules
