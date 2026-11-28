--!strict
-- Fórmulas propias del bastón de la maga. Traducido de Assets/Scripts/Core/Data/StaffDefinition.cs (Unity).
-- El disparo básico no gasta maná; la habilidad sí, y tiene enfriamiento. Usa los mismos 3 espacios de mejora que las
-- armas, con otro significado:
--   Cadencia (FireRate): velocidad del disparo básico.
--   Maná (Reload): más regeneración de maná y menos enfriamiento de la habilidad.
--   Poder (Damage): más daño del disparo básico y de la habilidad (multiplicador por nivel).
-- Las fórmulas comunes (cadencia, daño básico, nombres de las mejoras) están en WeaponDefinition.

local Mathf = require(script.Parent.Parent.Util.Mathf)

local StaffDefinition = {}

function StaffDefinition.AbilityDamageAt(staff: any, powerLevel: number): number
	return Mathf.RoundToInt(staff.abilityDamage * (1 + powerLevel * staff.damageUpgrade.step))
end

-- Daño del rayo cargado: el de carga completa con el Poder de la tienda (+step por nivel), escalado de
-- `zoltraakMinDamageFraction` a 1 según la carga (0 a 1).
function StaffDefinition.ZoltraakDamageAt(staff: any, powerLevel: number, charge: number): number
	local power = 1 + powerLevel * staff.damageUpgrade.step
	local scale = Mathf.Lerp(staff.zoltraakMinDamageFraction, 1, Mathf.Clamp01(charge))
	return Mathf.RoundToInt(staff.zoltraakDamage * power * scale)
end

function StaffDefinition.ZoltraakRadiusAt(staff: any, charge: number): number
	return Mathf.Lerp(staff.zoltraakMinRadius, staff.zoltraakMaxRadius, Mathf.Clamp01(charge))
end

function StaffDefinition.ManaRegenAt(staff: any, manaLevel: number): number
	return staff.manaRegen + manaLevel * staff.reloadUpgrade.step
end

function StaffDefinition.AbilityCooldownAt(staff: any, manaLevel: number): number
	return math.max(staff.abilityCooldown - manaLevel * staff.cooldownStep, staff.cooldownLimit)
end

return StaffDefinition
