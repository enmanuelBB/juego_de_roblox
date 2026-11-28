--!strict
-- Fórmulas y números fijos del árbol de la maga. Lo que se ajusta por nodo vive en los datos del árbol (el valor de cada
-- efecto); aquí quedan los tiempos y topes que no dependen del nodo.
-- Traducido de Assets/Scripts/Core/Data/FrierenTreeMath.cs (Unity). Distancias en metros (ver Util/Units).
-- PierceMultiplier numera a los enemigos desde 1 (en C#, desde 0).

local Mathf = require(script.Parent.Parent.Util.Mathf)

local FrierenTreeMath = {}

FrierenTreeMath.MinChargeSeconds = 0.3
FrierenTreeMath.FieldSlowCap = 0.8
FrierenTreeMath.PierceCap = 0.9
FrierenTreeMath.FocusDelay = 3
FrierenTreeMath.EchoDelay = 0.3
FrierenTreeMath.EchoRadiusFraction = 0.7
FrierenTreeMath.FrostSeconds = 3
FrierenTreeMath.PoisonLinger = 3
FrierenTreeMath.PoisonTick = 0.5
FrierenTreeMath.RainDropSeconds = 0.4
FrierenTreeMath.RainHeight = 12
-- Radio que usa el pulso con Dominio: abarca el mapa entero.
FrierenTreeMath.WholeMapRadius = 1000

-- Carga del rayo cargado con la reducción del árbol; nunca baja de MinChargeSeconds.
function FrierenTreeMath.ChargeSeconds(baseSeconds: number, reduction: number): number
	return math.max(FrierenTreeMath.MinChargeSeconds, baseSeconds - reduction)
end

-- Ralentización del campo con el bono de las mitades; tope FieldSlowCap.
function FrierenTreeMath.FieldSlow(baseFraction: number, bonus: number): number
	return math.min(FrierenTreeMath.FieldSlowCap, baseFraction + bonus)
end

-- Costo de maná con Eficiencia (0,4 = -40%), redondeado a entero (como Mathf.Round de Unity: al par en el medio).
function FrierenTreeMath.ManaCost(baseCost: number, reduction: number): number
	return Mathf.RoundToInt(baseCost * (1 - Mathf.Clamp01(reduction)))
end

-- Perforación creciente: el enemigo número `index` (1 = el primero) recibe x(1 + min((index - 1)·perEnemy, tope)).
function FrierenTreeMath.PierceMultiplier(index: number, perEnemy: number): number
	return 1 + math.min(math.max(0, index - 1) * perEnemy, FrierenTreeMath.PierceCap)
end

-- Daño de cada tick de veneno (cada PoisonTick s): fracción del disparo básico por segundo, con el bono. 0 sin el nodo.
function FrierenTreeMath.PoisonTickDamage(
	basicDamage: number,
	fractionPerSecond: number,
	bonusPercent: number
): number
	if fractionPerSecond <= 0 then
		return 0
	end
	local perTick = basicDamage * fractionPerSecond * (1 + bonusPercent) * FrierenTreeMath.PoisonTick
	return math.max(1, Mathf.RoundToInt(perTick))
end

-- Concentración: el multiplicador si pasaron FocusDelay s desde el último daño; si no (o sin el nodo), 1.
function FrierenTreeMath.RegenMultiplier(focusMultiplier: number, now: number, lastDamagedAt: number): number
	if focusMultiplier > 1 and now - lastDamagedAt >= FrierenTreeMath.FocusDelay then
		return focusMultiplier
	end
	return 1
end

-- Daño con un bono en fracción (0,3 = +30%), redondeado.
function FrierenTreeMath.Scale(damage: number, bonusPercent: number): number
	if bonusPercent <= 0 then
		return damage
	end
	return Mathf.RoundToInt(damage * (1 + bonusPercent))
end

return FrierenTreeMath
