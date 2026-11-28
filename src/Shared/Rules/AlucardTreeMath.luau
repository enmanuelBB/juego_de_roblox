--!strict
-- Números fijos y fórmulas de los efectos del árbol del vampiro (lo ajustable de cada opción va en el valor de su
-- efecto, en los datos del árbol). Traducido de Assets/Scripts/Core/Data/AlucardTreeMath.cs (Unity).
-- Las distancias están en metros (ver Util/Units).

local Mathf = require(script.Parent.Parent.Util.Mathf)

local AlucardTreeMath = {}

-- Pistolas
AlucardTreeMath.SilverEvery = 5
AlucardTreeMath.RicochetRange = 6
AlucardTreeMath.RapidFireDamagePenalty = 0.15
AlucardTreeMath.MinFireInterval = 0.05
AlucardTreeMath.MinReloadSeconds = 0.3
-- Q
AlucardTreeMath.ExplosiveRadius = 3
AlucardTreeMath.ExplosiveBleedStacks = 2
AlucardTreeMath.ExecuteThreshold = 0.3
-- Sangrado
AlucardTreeMath.ContagionRadius = 4
-- E
AlucardTreeMath.MistCancelGuardSeconds = 0.15
AlucardTreeMath.TrailDropSeconds = 0.25
AlucardTreeMath.TrailLifeSeconds = 3
AlucardTreeMath.TrailRadius = 1.2
AlucardTreeMath.BatsRadius = 4
AlucardTreeMath.BatsDamageMultiplier = 3
AlucardTreeMath.BatsStunSeconds = 1
-- F
AlucardTreeMath.UltKillCooldownCap = 10
AlucardTreeMath.TideDamageFraction = 0.5
-- Segundo aliento
AlucardTreeMath.SecondWindInvulnerableSeconds = 1

-- Balas de plata: el disparo número `shot` (desde 1) es de plata si es múltiplo de 5.
function AlucardTreeMath.IsSilverShot(shot: number): boolean
	return shot > 0 and shot % AlucardTreeMath.SilverEvery == 0
end

-- Segundos entre disparos con la cadencia extra del árbol (0,1 = +10% de cadencia), con un mínimo.
function AlucardTreeMath.FireInterval(baseInterval: number, cadencePercent: number): number
	if cadencePercent <= 0 then
		return baseInterval
	end
	return math.max(AlucardTreeMath.MinFireInterval, baseInterval / (1 + cadencePercent))
end

-- Tiempo de recarga menos la fracción del árbol (0,2 = -20%), con un mínimo.
function AlucardTreeMath.ReloadTime(baseSeconds: number, reductionPercent: number): number
	if reductionPercent <= 0 then
		return baseSeconds
	end
	return math.max(AlucardTreeMath.MinReloadSeconds, baseSeconds * (1 - Mathf.Clamp01(reductionPercent)))
end

-- Daño multiplicado, nunca menos de 1.
function AlucardTreeMath.Scale(damage: number, multiplier: number): number
	return math.max(1, Mathf.RoundToInt(damage * multiplier))
end

-- Disparo pesado con Calibre (+%) y Ejecución (x(1 + bono) si al enemigo le queda menos del 30% de vida antes del golpe).
function AlucardTreeMath.HeavyShotDamage(
	baseDamage: number,
	damagePercent: number,
	executeBonus: number,
	targetHealthFraction: number
): number
	local multiplier = 1 + damagePercent
	if executeBonus > 0 and targetHealthFraction < AlucardTreeMath.ExecuteThreshold then
		multiplier *= 1 + executeBonus
	end
	return AlucardTreeMath.Scale(baseDamage, multiplier)
end

-- Contagio: pilas que pasa un enemigo al morir (la fracción de las suyas, redondeando hacia arriba).
function AlucardTreeMath.ContagionStacks(stacks: number, fraction: number): number
	if stacks <= 0 or fraction <= 0 then
		return 0
	end
	return math.ceil(stacks * fraction)
end

-- Sed insaciable: cuánto baja esta muerte el enfriamiento de la F sin pasar el tope de 10 s por lanzamiento.
function AlucardTreeMath.KillCooldownStep(alreadyReduced: number, perKill: number): number
	return math.clamp(AlucardTreeMath.UltKillCooldownCap - alreadyReduced, 0, math.max(0, perKill))
end

-- Segundo aliento: vida con la que queda el jugador (la fracción de su máximo, al menos 1).
function AlucardTreeMath.SecondWindHealth(maxHealth: number, fraction: number): number
	return math.max(1, Mathf.RoundToInt(maxHealth * fraction))
end

-- Fuego rápido: quita la fracción al daño ya calculado (después de los bonos), nunca menos de 1.
function AlucardTreeMath.DamageAfterPenalty(damage: number, penalty: number): number
	if penalty <= 0 then
		return damage
	end
	return math.max(1, Mathf.RoundToInt(damage * (1 - penalty)))
end

return AlucardTreeMath
