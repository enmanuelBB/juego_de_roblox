--!strict
-- Fórmulas de un arma. Traducido de Assets/Scripts/Core/Data/WeaponDefinition.cs (Unity).
-- Las armas son tablas de datos (GameData.Weapon(id) o GameData.New("WeaponDefinition", ...)). La espada y el bastón
-- (SwordDefinition y StaffDefinition en C#, que heredan de WeaponDefinition) cambian algunas fórmulas: aquí cada
-- función mira `weapon._class` para hacer lo mismo que el método virtual de C#.

local Mathf = require(script.Parent.Parent.Util.Mathf)
local UpgradeType = require(script.Parent.UpgradeType)
local UpgradeStat = require(script.Parent.UpgradeStat)

type UpgradeType = UpgradeType.UpgradeType
type UpgradeStat = UpgradeStat.UpgradeStat

local WeaponDefinition = {}

local SWORD = "SwordDefinition"
local STAFF = "StaffDefinition"

-- Falso para armas sin cargador (la espada y el bastón).
function WeaponDefinition.UsesAmmo(weapon: any): boolean
	return weapon._class ~= SWORD and weapon._class ~= STAFF
end

-- Verdadero si el arma aplica sangrado (muestra la fila de mejora en la estación). La espada y el bastón no sangran.
function WeaponDefinition.AppliesBleed(weapon: any): boolean
	if weapon._class == SWORD or weapon._class == STAFF then
		return false
	end
	return weapon.baseBleedPerHit > 0
end

-- Pilas de sangrado por impacto con el nivel de mejora indicado.
function WeaponDefinition.BleedPerHitAt(weapon: any, level: number): number
	if not WeaponDefinition.AppliesBleed(weapon) then
		return 0
	end
	return weapon.baseBleedPerHit + Mathf.RoundToInt(level * weapon.bleedUpgrade.step)
end

local LABELS: { [string]: { [UpgradeType]: string } } = {
	[SWORD] = { FireRate = "Cadencia", Reload = "Aturdir", Damage = "Daño", Bleed = "Sangrado" },
	[STAFF] = { FireRate = "Cadencia", Reload = "Maná", Damage = "Poder", Bleed = "Sangrado" },
}

-- Nombre de cada mejora para el menú; la espada y el bastón las nombran distinto.
function WeaponDefinition.UpgradeLabel(weapon: any, kind: UpgradeType): string
	local labels = LABELS[weapon._class]
	return if labels then labels[kind] else UpgradeType.DisplayName(kind)
end

function WeaponDefinition.FireRateAt(weapon: any, level: number): number
	return math.max(weapon.fireRate - level * weapon.fireRateUpgrade.step, weapon.fireRateUpgrade.limit)
end

-- Con el bastón, el nivel de Poder multiplica el daño en vez de sumarlo (step = fracción por nivel).
function WeaponDefinition.DamageAt(weapon: any, level: number): number
	if weapon._class == STAFF then
		return Mathf.RoundToInt(weapon.damage * (1 + level * weapon.damageUpgrade.step))
	end
	return weapon.damage + Mathf.RoundToInt(level * weapon.damageUpgrade.step)
end

function WeaponDefinition.ReloadTimeAt(weapon: any, level: number): number
	return math.max(weapon.reloadTime - level * weapon.reloadUpgrade.step, weapon.reloadUpgrade.limit)
end

function WeaponDefinition.GetUpgrade(weapon: any, kind: UpgradeType): UpgradeStat
	if kind == UpgradeType.FireRate then
		return weapon.fireRateUpgrade
	elseif kind == UpgradeType.Reload then
		return weapon.reloadUpgrade
	elseif kind == UpgradeType.Bleed then
		return weapon.bleedUpgrade
	end
	return weapon.damageUpgrade
end

return WeaponDefinition
