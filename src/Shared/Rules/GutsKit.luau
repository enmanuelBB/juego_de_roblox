--!strict
-- Cuentas del kit de Guts (espada, Llamarada, salva de la Embestida y Armadura).
-- Traducido de Assets/Scripts/Gameplay/Player/Shooting.cs (SwingSword), Weapons/WeaponState.cs (Damage),
-- Player/FlameBurst.cs (Cast), Player/GutsDash.cs (Volley) y Player/BerserkArmor.cs (Unity), sin los bonos del
-- árbol: en la fase 5 no se aplican (kit base; llegan con la ventana del árbol en la fase 6).

local Data = script.Parent.Parent.Data
local AbilityDefinition = require(Data.AbilityDefinition)
local WeaponDefinition = require(Data.WeaponDefinition)
local FuryMeter = require(script.Parent.FuryMeter)
local Mathf = require(script.Parent.Parent.Util.Mathf)

local GutsKit = {}

GutsKit.ShotSpacing = 0.12 -- segundos entre un disparo de la salva y el siguiente (GutsDash.cs)

export type Flame = {
	Damage: number, -- daño inicial
	Tick: number, -- daño de cada tick de la quemadura
	Seconds: number, -- cuánto dura la quemadura
	TickSeconds: number,
}

-- Daño de la espada con la armadura (WeaponState.Damage): nunca baja del daño base.
function GutsKit.SwordDamage(sword: any, level: number, berserkMultiplier: number): number
	local base = WeaponDefinition.DamageAt(sword, level)
	return math.max(base, Mathf.RoundToInt(base * berserkMultiplier))
end

-- Golpe potenciado por la Furia llena (x furyDamageMultiplier).
function GutsKit.Empower(damage: number, sword: any): number
	return Mathf.RoundToInt(damage * sword.furyDamageMultiplier)
end

-- Segundos entre golpes; la armadura los acelera (cadenceMultiplier 0,5 = el doble de rápido).
function GutsKit.SwingInterval(sword: any, level: number, cadenceMultiplier: number): number
	return WeaponDefinition.FireRateAt(sword, level) * cadenceMultiplier
end

-- Apertura del golpe: la de la espada o, con la armadura puesta, la de la armadura (360°) si es mayor.
function GutsKit.SwingArc(sword: any, armorArc: number?): number
	return if armorArc then math.max(sword.arcDegrees, armorArc) else sword.arcDegrees
end

-- Furia que suma un golpe no potenciado; la armadura la multiplica (furyGainMultiplier).
function GutsKit.FuryGain(sword: any, enemiesHit: number, furyGainMultiplier: number): number
	return FuryMeter.GainForHits(enemiesHit, sword.furyPerEnemyHit, sword.furyMaxPerSwing)
		* furyGainMultiplier
end

-- Daño inicial y quemadura de la llamarada. Potenciada: x furyDamageMultiplier en las dos.
function GutsKit.Flame(ability: any, rank: number, swordDamage: number, empowered: boolean, sword: any): Flame
	local multiplier = if empowered then sword.furyDamageMultiplier else 1
	return {
		Damage = AbilityDefinition.FlameDamageFor(ability, swordDamage, rank, multiplier),
		Tick = AbilityDefinition.BurnTickDamageFor(ability, swordDamage, multiplier),
		Seconds = AbilityDefinition.BurnSecondsAt(ability, rank),
		TickSeconds = ability.burnTickSeconds,
	}
end

-- Daño de cada disparo de la salva de la embestida. Potenciada: x furyDamageMultiplier.
function GutsKit.DashShotDamage(
	ability: any,
	rank: number,
	swordDamage: number,
	empowered: boolean,
	sword: any
): number
	local multiplier = if empowered then sword.furyDamageMultiplier else 1
	return AbilityDefinition.SwordScaledDamageFor(ability, swordDamage, rank, multiplier)
end

-- Cuánto dura la invulnerabilidad de la embestida: el dash, el levantarse y la salva entera.
function GutsKit.InvulnerableSeconds(ability: any, shots: number): number
	return ability.dashSeconds + ability.riseSeconds + math.max(0, shots - 1) * GutsKit.ShotSpacing
end

return GutsKit
