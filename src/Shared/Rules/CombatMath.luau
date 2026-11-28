--!strict
-- Fórmulas de daño por segundo para comparar personajes y proteger el balance con tests.
-- "Sostenido" incluye recargas (armas) o el límite de maná y enfriamiento (habilidad del bastón).
-- Traducido de Assets/Scripts/Core/Data/CombatMath.cs (Unity).

local Data = script.Parent.Parent.Data
local UpgradeType = require(Data.UpgradeType)
local WeaponDefinition = require(Data.WeaponDefinition)
local StaffDefinition = require(Data.StaffDefinition)

local CombatMath = {}

-- Enemigos en fila con los que se compara el DPS de la maga (CharacterInfo.LineTargets en Unity).
CombatMath.LineTargets = 4

-- balas × daño ÷ (balas × cadencia + recarga), con balas = cañones × cargador. Los disparos se turnan entre los
-- cañones (una bala por clic), así que más cañones NO suben el daño por segundo: solo hay más balas por recarga
-- y por eso se pierde menos tiempo recargando.
function CombatMath.GunSustainedDps(
	weapon: any,
	fireRateLevel: number,
	reloadLevel: number,
	damageLevel: number
): number
	local bullets = weapon.barrels * weapon.magazineSize
	local cycle = bullets * WeaponDefinition.FireRateAt(weapon, fireRateLevel)
		+ WeaponDefinition.ReloadTimeAt(weapon, reloadLevel)
	return bullets * WeaponDefinition.DamageAt(weapon, damageLevel) / cycle
end

function CombatMath.StaffBasicDps(staff: any, fireRateLevel: number, damageLevel: number): number
	return WeaponDefinition.DamageAt(staff, damageLevel) / WeaponDefinition.FireRateAt(staff, fireRateLevel)
end

-- Segundos entre dos habilidades seguidas: el mayor entre el enfriamiento y lo que tarda en regenerarse el maná.
function CombatMath.StaffAbilityInterval(staff: any, manaLevel: number): number
	return math.max(
		StaffDefinition.AbilityCooldownAt(staff, manaLevel),
		staff.abilityManaCost / StaffDefinition.ManaRegenAt(staff, manaLevel)
	)
end

-- targetsInLine: enemigos que atraviesa cada rayo (la habilidad daña a todos).
function CombatMath.StaffSustainedDps(
	staff: any,
	fireRateLevel: number,
	manaLevel: number,
	damageLevel: number,
	targetsInLine: number
): number
	local basic = CombatMath.StaffBasicDps(staff, fireRateLevel, damageLevel)
	local ability = targetsInLine
		* StaffDefinition.AbilityDamageAt(staff, damageLevel)
		/ CombatMath.StaffAbilityInterval(staff, manaLevel)
	return basic + ability
end

-- Nivel máximo de cada mejora de un arma, en el orden FireRate, Reload, Damage.
function CombatMath.MaxLevels(weapon: any): { number }
	return {
		WeaponDefinition.GetUpgrade(weapon, UpgradeType.FireRate).maxLevel,
		WeaponDefinition.GetUpgrade(weapon, UpgradeType.Reload).maxLevel,
		WeaponDefinition.GetUpgrade(weapon, UpgradeType.Damage).maxLevel,
	}
end

return CombatMath
