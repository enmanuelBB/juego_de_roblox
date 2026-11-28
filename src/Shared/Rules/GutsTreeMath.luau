--!strict
-- Números fijos y fórmulas de los efectos del árbol ampliado del espadachín (lo ajustable de cada opción va en el valor
-- de su efecto, en los datos del árbol). Traducido de Assets/Scripts/Core/Data/GutsTreeMath.cs (Unity).
-- Distancias en metros (ver Util/Units). PierceFactor numera a los enemigos desde 1 (en C#, desde 0).

local Mathf = require(script.Parent.Parent.Util.Mathf)

local GutsTreeMath = {}

-- Espada
GutsTreeMath.MomentumCap = 0.5
GutsTreeMath.MomentumResetSeconds = 3
GutsTreeMath.HeavyCadencePenalty = 1.25 -- Dragonslayer pesado: -20% de cadencia
GutsTreeMath.KnockbackMeters = 1.5
GutsTreeMath.KnockbackSeconds = 0.15
-- E
GutsTreeMath.PierceMinFactor = 0.4
GutsTreeMath.PierceRadius = 0.5
GutsTreeMath.ExplosiveRadius = 2.5
-- Almas
GutsTreeMath.SoulBurstRadius = 3
GutsTreeMath.SoulMagnetSpeed = 8
-- Q
GutsTreeMath.GroundTickSeconds = 0.5
-- F y Vitalidad
GutsTreeMath.FinalRoarRadius = 6
GutsTreeMath.LowLifeFloor = 0.1
GutsTreeMath.LastStandThreshold = 0.3

-- Remolino: el golpe número `swingNumber` (desde 1) es de 360° si es múltiplo de `every`.
function GutsTreeMath.IsWhirlSwing(swingNumber: number, every: number): boolean
	return every > 0 and swingNumber > 0 and swingNumber % every == 0
end

-- Grados del cono de la espada: el normal más el del árbol, o 360° si el golpe es completo (Remolino o Furia desatada).
function GutsTreeMath.SwingArc(baseArc: number, arcBonus: number, full: boolean): number
	return if full then 360 else baseArc + arcBonus
end

-- Alcance de la espada; con Furia desatada y la barra llena se multiplica.
function GutsTreeMath.SwingRange(
	baseRange: number,
	rangeBonus: number,
	unleashedMultiplier: number,
	empowered: boolean
): number
	local range = baseRange + rangeBonus
	return if empowered and unleashedMultiplier > 0 then range * unleashedMultiplier else range
end

-- Segundos entre golpes; Dragonslayer pesado los alarga.
function GutsTreeMath.SwingInterval(interval: number, heavy: boolean): number
	return if heavy then interval * GutsTreeMath.HeavyCadencePenalty else interval
end

-- Daño de la espada con Dragonslayer pesado e Impulso, nunca menos de 1.
function GutsTreeMath.SwordDamage(baseDamage: number, heavyBonus: number, momentum: number): number
	return math.max(1, Mathf.RoundToInt(baseDamage * (1 + heavyBonus) * (1 + momentum)))
end

-- Impulso tras un golpe: suma por enemigo golpeado hasta el tope; un golpe sin objetivos lo pierde.
function GutsTreeMath.NextMomentum(current: number, enemiesHit: number, perEnemy: number): number
	if enemiesHit <= 0 or perEnemy <= 0 then
		return 0
	end
	return math.min(GutsTreeMath.MomentumCap, current + perEnemy * enemiesHit)
end

-- Impulso que queda tras un rato sin golpear a nadie.
function GutsTreeMath.MomentumAfterIdle(current: number, secondsSinceLastHit: number): number
	return if secondsSinceLastHit > GutsTreeMath.MomentumResetSeconds then 0 else current
end

-- Ejecutor: un aturdido normal con menos vida que el umbral muere de un golpe.
function GutsTreeMath.ShouldExecute(
	threshold: number,
	stunned: boolean,
	boss: boolean,
	healthFraction: number
): boolean
	return threshold > 0 and stunned and not boss and healthFraction < threshold
end

-- Multiplicador de la Furia llena: el de la espada, o el de Ira contenida si es mayor.
function GutsTreeMath.FuryMultiplier(baseMultiplier: number, empower: number): number
	return math.max(baseMultiplier, empower)
end

-- Perforante: fracción del daño que recibe el enemigo número `index` (1 = el primero).
function GutsTreeMath.PierceFactor(index: number, step: number): number
	if step <= 0 then
		return 1
	end
	return math.max(GutsTreeMath.PierceMinFactor, 1 - step * (index - 1))
end

-- Bestia sin freno: daño extra según la vida que falta (máximo con el 10% o menos).
function GutsTreeMath.LowLifeBonus(healthFraction: number, maxBonus: number): number
	if maxBonus <= 0 then
		return 0
	end
	return maxBonus * Mathf.Clamp01((1 - healthFraction) / (1 - GutsTreeMath.LowLifeFloor))
end

-- Lucha sin fin: multiplicador del daño recibido con poca vida.
function GutsTreeMath.LastStandMultiplier(healthFraction: number, reduction: number): number
	return if reduction > 0 and healthFraction < GutsTreeMath.LastStandThreshold then 1 - reduction else 1
end

-- Cazador: segundos que adelanta una muerte la recarga de la E.
function GutsTreeMath.HunterSeconds(cooldown: number, fraction: number): number
	return math.max(0, cooldown * fraction)
end

return GutsTreeMath
