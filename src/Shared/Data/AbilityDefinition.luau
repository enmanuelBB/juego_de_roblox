--!strict
-- Fórmulas de una habilidad de personaje (Q, E, F). Traducido de Assets/Scripts/Core/Data/AbilityDefinition.cs (Unity).
-- Un solo tipo de datos para todas: cada clase (`kind`: "HeavyShot", "Mist", "Ultimate", "FlameBurst", "Dash",
-- "Berserk", "ManaBeam", "FlowerField", "ManaPulse") usa solo los campos de su sección. Los rangos van de 1 en adelante:
-- el rango 1 usa los valores base y cada rango más suma los "...PerRank".

local Mathf = require(script.Parent.Parent.Util.Mathf)
local Format = require(script.Parent.Parent.Util.Format)

local AbilityDefinition = {}

local function steps(rank: number): number
	return math.max(0, rank - 1)
end

function AbilityDefinition.CooldownAt(ability: any, rank: number): number
	return math.max(0.1, ability.cooldown - steps(rank) * ability.cooldownPerRank)
end

function AbilityDefinition.DamageMultiplierAt(ability: any, rank: number): number
	return ability.damageMultiplier + steps(rank) * ability.damagePerRank
end

function AbilityDefinition.DurationAt(ability: any, rank: number): number
	return ability.duration + steps(rank) * ability.durationPerRank
end

function AbilityDefinition.SpeedMultiplierAt(ability: any, rank: number): number
	return ability.speedMultiplier + steps(rank) * ability.speedPerRank
end

function AbilityDefinition.LifeStealAt(ability: any, rank: number): number
	return Mathf.Clamp01(ability.lifeSteal + steps(rank) * ability.lifeStealPerRank)
end

-- Multiplicador de daño de la armadura Berserker en un rango (1,4 / 1,5 / 1,6).
function AbilityDefinition.BerserkDamageAt(ability: any, rank: number): number
	return AbilityDefinition.DamageMultiplierAt(ability, rank)
end

-- Fracción de vida máxima que drena por segundo en un rango (nunca negativa).
function AbilityDefinition.BerserkDrainAt(ability: any, rank: number): number
	return math.max(0, ability.drainFractionPerSecond - steps(rank) * ability.drainPerRank)
end

-- Segundos que dura la quemadura en un rango.
function AbilityDefinition.BurnSecondsAt(ability: any, rank: number): number
	return AbilityDefinition.DurationAt(ability, rank)
end

-- Vida que se recupera por un daño directo (50% con la definitiva en rango 1).
function AbilityDefinition.LifeStealFor(ability: any, damage: number, rank: number?): number
	return math.max(0, Mathf.RoundToInt(damage * AbilityDefinition.LifeStealAt(ability, rank or 1)))
end

-- Daño que reciben los vecinos de la explosión (mínimo 1).
function AbilityDefinition.ExplosionDamageFor(ability: any, bulletDamage: number): number
	return math.max(1, Mathf.RoundToInt(bulletDamage * ability.explosionFraction))
end

-- Pilas de sangrado de un disparo básico mientras dura la definitiva.
function AbilityDefinition.BoostedBleed(ability: any, stacksPerHit: number): number
	return math.max(0, Mathf.RoundToInt(stacksPerHit * ability.bleedMultiplier))
end

-- Daño de una habilidad que escala con la espada: daño de la espada x multiplicador del rango (x más con Furia).
-- Mínimo 1.
function AbilityDefinition.SwordScaledDamageFor(
	ability: any,
	swordDamage: number,
	rank: number,
	empower: number?
): number
	local multiplier = AbilityDefinition.DamageMultiplierAt(ability, rank) * (empower or 1)
	return math.max(1, Mathf.RoundToInt(swordDamage * multiplier))
end

-- Daño inicial de la llamarada: igual que SwordScaledDamageFor.
function AbilityDefinition.FlameDamageFor(
	ability: any,
	swordDamage: number,
	rank: number,
	empower: number?
): number
	return AbilityDefinition.SwordScaledDamageFor(ability, swordDamage, rank, empower)
end

-- Daño de cada tick de la quemadura: fracción por segundo del daño de la espada x el intervalo. Mínimo 1.
function AbilityDefinition.BurnTickDamageFor(ability: any, swordDamage: number, empower: number?): number
	local perTick = swordDamage
		* ability.burnDamageFractionPerSecond
		* ability.burnTickSeconds
		* (empower or 1)
	return math.max(1, Mathf.RoundToInt(perTick))
end

-- Daño de la habilidad a partir del daño de una bala del arma equipada (mínimo 1).
function AbilityDefinition.DamageFor(ability: any, bulletDamage: number, rank: number?): number
	return math.max(
		1,
		Mathf.RoundToInt(bulletDamage * AbilityDefinition.DamageMultiplierAt(ability, rank or 1))
	)
end

-- Texto corto de lo que hace la habilidad en un rango (para la estación de mejoras).
function AbilityDefinition.DescribeRank(ability: any, rank: number): string
	if rank < 1 then
		return "Sin aprender"
	end
	local A = AbilityDefinition
	local cd = Format.Short(A.CooldownAt(ability, rank)) .. " s de enfriamiento"
	local kind = ability.kind
	if kind == "HeavyShot" then
		return "Daño x" .. Format.Short(A.DamageMultiplierAt(ability, rank)) .. " · " .. cd
	elseif kind == "Mist" then
		local speed = Mathf.RoundToInt((A.SpeedMultiplierAt(ability, rank) - 1) * 100)
		return Format.Short(A.DurationAt(ability, rank)) .. " s · velocidad +" .. speed .. "% · " .. cd
	elseif kind == "Dash" then
		return "Daño x" .. Format.Short(A.DamageMultiplierAt(ability, rank)) .. " al más cercano · " .. cd
	elseif kind == "Berserk" then
		local drain = Format.Short(A.BerserkDrainAt(ability, rank) * 100)
		return "Daño x"
			.. Format.Fixed(A.BerserkDamageAt(ability, rank), 1)
			.. " · drena "
			.. drain
			.. "% por s · "
			.. cd
	elseif kind == "FlameBurst" then
		local damage = Format.Short(A.DamageMultiplierAt(ability, rank))
		return "Daño x"
			.. damage
			.. " · quema "
			.. Format.Short(A.DurationAt(ability, rank))
			.. " s · "
			.. cd
	elseif kind == "ManaBeam" then
		return "Rayo que atraviesa enemigos · daño, maná y enfriamiento del bastón"
	elseif kind == "FlowerField" then
		local heal = Format.Short(ability.fieldHealFractionPerSecond * 100)
		local slow = Mathf.RoundToInt(ability.fieldSlowFraction * 100)
		return `Radio {Format.Short(ability.radius)} m · {Format.Short(A.DurationAt(ability, rank))} s · cura {heal}% por s · `
			.. `enemigos -{slow}% · {cd}`
	elseif kind == "ManaPulse" then
		local stun = Format.Short(ability.pulseStunSeconds)
		return Format.Short(A.DurationAt(ability, rank))
			.. " s · aturde "
			.. stun
			.. " s · rayo instantáneo · "
			.. cd
	end
	local steal = Mathf.RoundToInt(A.LifeStealAt(ability, rank) * 100)
	return Format.Short(A.DurationAt(ability, rank)) .. " s · robo de vida " .. steal .. "% · " .. cd
end

return AbilityDefinition
