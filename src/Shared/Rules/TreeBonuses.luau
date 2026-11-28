--!strict
-- Lo que suman los nodos comprados de un árbol de habilidades. Traducido de Assets/Scripts/Core/Data/TreeBonuses.cs y
-- del método Apply de SkillTreeRules.cs (Unity).
-- Cada efecto de un nodo ({ type, value } en los datos) cambia un campo de los bonos de una de estas formas:
--   "add"     suma el valor              "addInt" suma el valor redondeado (como Mathf.RoundToInt)
--   "max"     se queda con el mayor      "maxInt" el mayor, redondeado
--   "flag"    se enciende si valor > 0   "set"    toma el valor si es > 0
-- Las opciones "elige 1" guardan su número; 0 = sin el nodo.

local Mathf = require(script.Parent.Parent.Util.Mathf)

export type Mode = "add" | "addInt" | "max" | "maxInt" | "flag" | "set"

-- Tipo de efecto → { campo de los bonos, forma }. RapidFire es especial (ver Apply).
local EFFECTS: { [string]: { any } } = {
	MaxHealth = { "MaxHealthBonus", "addInt" },
	MoveSpeedPercent = { "SpeedPercent", "add" },
	DamagePercent = { "DamagePercent", "add" },
	HeavyShotExtraBullets = { "HeavyShotExtraBullets", "addInt" },
	HeavyShotExtraCharges = { "HeavyShotExtraCharges", "addInt" },
	HeavyShotCooldown = { "HeavyShotCooldownReduction", "add" },
	MistBleedOnPass = { "MistBleedOnPass", "addInt" },
	MistSlow = { "MistSlow", "add" },
	MistDuration = { "MistDurationBonus", "add" },
	MistCooldown = { "MistCooldownReduction", "add" },
	UltDuration = { "UltDurationBonus", "add" },
	UltCooldown = { "UltCooldownReduction", "add" },
	UltLifeSteal = { "UltLifeStealBonus", "add" },
	StunChance = { "StunChanceBonus", "add" },
	StunnedDamagePercent = { "StunnedDamagePercent", "add" },
	FuryGainPercent = { "FuryGainPercent", "add" },
	SoulHealBonus = { "SoulHealBonus", "add" },
	FlameBurnSeconds = { "FlameBurnSecondsBonus", "add" },
	FlameCone = { "FlameConeBonus", "add" },
	FlameBurnDamagePercent = { "FlameBurnDamagePercent", "add" },
	FlameRange = { "FlameRangeBonus", "add" },
	DashExtraCharges = { "DashExtraCharges", "addInt" },
	DashExtraShots = { "DashExtraShots", "addInt" },
	DashDistance = { "DashDistanceBonus", "add" },
	DashCooldown = { "DashCooldownReduction", "add" },
	BerserkDamage = { "BerserkDamageBonus", "add" },
	BerserkDamageTaken = { "BerserkDamageTakenReduction", "add" },
	RoarStun = { "RoarStunBonus", "add" },
	RoarRadius = { "RoarRadiusBonus", "add" },
	ZoltraakDamagePercent = { "ZoltraakDamagePercent", "add" },
	ZoltraakChargeTime = { "ZoltraakChargeReduction", "add" },
	ZoltraakRadius = { "ZoltraakRadiusBonus", "add" },
	ZoltraakOvercharge = { "ZoltraakOvercharge", "flag" },
	ZoltraakEcho = { "ZoltraakEchoFraction", "max" },
	ZoltraakFrost = { "ZoltraakFrostSlow", "max" },
	ManaMax = { "ManaMaxBonus", "add" },
	ManaRegen = { "ManaRegenBonus", "add" },
	ManaCostPercent = { "ManaCostReduction", "add" },
	ManaOnKill = { "ManaOnKill", "add" },
	ManaFocus = { "ManaFocusMultiplier", "max" },
	BeamDamagePercent = { "BeamDamagePercent", "add" },
	BeamRadius = { "BeamRadiusBonus", "add" },
	BeamCooldown = { "BeamCooldownReduction", "add" },
	BeamExtraCharges = { "BeamExtraCharges", "addInt" },
	BeamFrost = { "BeamFrostSlow", "max" },
	BeamPierceDamage = { "BeamPierceDamage", "add" },
	FieldRadius = { "FieldRadiusBonus", "add" },
	FieldDuration = { "FieldDurationBonus", "add" },
	FieldCooldown = { "FieldCooldownReduction", "add" },
	FieldHeal = { "FieldHealBonus", "add" },
	FieldSlow = { "FieldSlowBonus", "add" },
	FieldPoison = { "FieldPoison", "max" },
	FieldPoisonDamagePercent = { "FieldPoisonDamagePercent", "add" },
	PulseDuration = { "PulseDurationBonus", "add" },
	PulseStun = { "PulseStunBonus", "add" },
	PulseCooldown = { "PulseCooldownReduction", "add" },
	PulseWholeMap = { "PulseWholeMap", "flag" },
	PulseZoltraakRain = { "PulseRainInterval", "set" },
	PulseFinalBlast = { "PulseFinalBlastMultiplier", "max" },
	PulseMark = { "PulseMarkBonus", "max" },
	FireRatePercent = { "FireRatePercent", "add" },
	MagazineExtra = { "MagazineExtra", "addInt" },
	ReloadPercent = { "ReloadPercent", "add" },
	SilverBullets = { "SilverMultiplier", "max" },
	Ricochet = { "RicochetFraction", "max" },
	HeavyShotDamagePercent = { "HeavyShotDamagePercent", "add" },
	HeavyShotExplosive = { "HeavyShotExplosiveFraction", "max" },
	HeavyShotExecute = { "HeavyShotExecuteBonus", "max" },
	BleedCap = { "BleedCapBonus", "addInt" },
	BleedDamageFraction = { "BleedDamageFraction", "add" },
	BleedPerHit = { "BleedPerHitBonus", "addInt" },
	Hemorrhage = { "HemorrhageTicks", "maxInt" },
	Contagion = { "ContagionFraction", "max" },
	BleedFeast = { "BleedFeastHeal", "maxInt" },
	MistTrail = { "MistTrailStacks", "maxInt" },
	MistAmbush = { "MistAmbushMultiplier", "max" },
	MistBats = { "MistBatsStacks", "maxInt" },
	UltKillCooldown = { "UltKillCooldown", "max" },
	UltRiverTide = { "UltRiverTide", "max" },
	UltBleedHaste = { "UltBleedHaste", "max" },
	SecondWind = { "SecondWindFraction", "max" },
	SwordArc = { "SwordArcBonus", "add" },
	SwordRange = { "SwordRangeBonus", "add" },
	SwordWhirl = { "SwordWhirlEvery", "maxInt" },
	SwordHeavy = { "SwordHeavyBonus", "max" },
	SwordMomentum = { "SwordMomentumPerEnemy", "max" },
	StunSpread = { "StunSpreadRadius", "max" },
	StunExecute = { "StunExecuteThreshold", "max" },
	StunDuration = { "StunDurationBonus", "max" },
	FuryEmpower = { "FuryEmpowerMultiplier", "max" },
	FuryUnleashed = { "FuryUnleashedRange", "max" },
	FuryEcho = { "FuryEchoRefill", "max" },
	SoulPickupRadius = { "SoulPickupRadiusBonus", "add" },
	SoulLifetime = { "SoulLifetimeBonus", "add" },
	SoulFury = { "SoulFury", "max" },
	SoulBurst = { "SoulBurstMultiplier", "max" },
	SoulMagnet = { "SoulMagnetRadius", "max" },
	FlameGround = { "FlameGroundSeconds", "max" },
	FlameSpread = { "FlameSpreadRadius", "max" },
	FlameExtraCharges = { "FlameExtraCharges", "maxInt" },
	DashShotDamagePercent = { "DashShotDamagePercent", "add" },
	DashExplosive = { "DashExplosiveFraction", "max" },
	DashHunter = { "DashHunterFraction", "max" },
	DashPierce = { "DashPierceStep", "max" },
	BerserkLowLife = { "BerserkLowLifeBonus", "max" },
	BerserkSoulHeal = { "BerserkSoulHealMultiplier", "max" },
	BerserkFinalRoar = { "BerserkFinalRoarMultiplier", "max" },
	LastStand = { "LastStandReduction", "max" },
}

local FLAGS = { ZoltraakOvercharge = true, PulseWholeMap = true }

local TreeBonuses = {}

-- Bonos vacíos (todo en 0 o false): como `new TreeBonuses()` / `TreeBonuses.None` en C#.
function TreeBonuses.new(): { [string]: any }
	local bonuses: { [string]: any } = { RapidFirePenalty = 0 }
	for _, entry in EFFECTS do
		local field = entry[1]
		bonuses[field] = if FLAGS[field] then false else 0
	end
	return bonuses
end

-- Suma un efecto ({ type, value }) a los bonos. Los tipos desconocidos se ignoran.
function TreeBonuses.Apply(bonuses: { [string]: any }, effect: any, rapidFirePenalty: number)
	local value: number = effect.value or 0
	if effect.type == "RapidFire" then
		bonuses.FireRatePercent += value
		bonuses.RapidFirePenalty = rapidFirePenalty
		return
	end
	local entry = EFFECTS[effect.type]
	if entry == nil then
		return
	end
	local field, mode = entry[1], entry[2] :: Mode
	if mode == "add" then
		bonuses[field] += value
	elseif mode == "addInt" then
		bonuses[field] += Mathf.RoundToInt(value)
	elseif mode == "max" then
		bonuses[field] = math.max(bonuses[field], value)
	elseif mode == "maxInt" then
		bonuses[field] = math.max(bonuses[field], Mathf.RoundToInt(value))
	elseif mode == "flag" then
		bonuses[field] = bonuses[field] or value > 0
	elseif mode == "set" then
		if value > 0 then
			bonuses[field] = value
		end
	end
end

function TreeBonuses.SpeedMultiplier(bonuses: { [string]: any }): number
	return 1 + bonuses.SpeedPercent
end

function TreeBonuses.DamageMultiplier(bonuses: { [string]: any }): number
	return 1 + bonuses.DamagePercent
end

-- Daño contra un enemigo aturdido con el bono del árbol.
function TreeBonuses.ScaleVsStunned(
	bonuses: { [string]: any },
	damage: number,
	targetStunned: boolean
): number
	if targetStunned and bonuses.StunnedDamagePercent > 0 then
		return Mathf.RoundToInt(damage * (1 + bonuses.StunnedDamagePercent))
	end
	return damage
end

return TreeBonuses
