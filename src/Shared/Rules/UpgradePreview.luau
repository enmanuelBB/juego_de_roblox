--!strict
-- Lo que muestra el menú de la estación de mejoras para cada mejora de un arma: nombre, nivel, precio y el stat antes y
-- después. Sigue a UpgradeMenuUI.cs (Refresh, UpgradeLabel, StunLabel y BleedLabel) y WeaponState.cs (Unity), con las
-- fórmulas de WeaponDefinition, SwordDefinition y StaffDefinition. Lo usan el menú (cliente) y la estación
-- (servidor, para saber qué mejoras tiene cada arma).

local Data = script.Parent.Parent.Data
local WeaponDefinition = require(Data.WeaponDefinition)
local SwordDefinition = require(Data.SwordDefinition)
local StaffDefinition = require(Data.StaffDefinition)
local UpgradeType = require(Data.UpgradeType)
local UpgradeStat = require(Data.UpgradeStat)
local Format = require(script.Parent.Parent.Util.Format)

local UpgradePreview = {}

export type Preview = {
	Label: string,
	Level: number,
	Max: number,
	Price: number?, -- nil en el tope
	Now: string,
	Next: string?, -- nil en el tope
}

-- Las mejoras que tiene el arma, en el orden de UpgradeType: el sangrado solo si el arma sangra.
function UpgradePreview.Kinds(weapon: any): { UpgradeType.UpgradeType }
	local kinds: { UpgradeType.UpgradeType } = {}
	for _, kind in UpgradeType.Order do
		if kind ~= UpgradeType.Bleed or WeaponDefinition.AppliesBleed(weapon) then
			table.insert(kinds, kind)
		end
	end
	return kinds
end

-- El valor del stat de esa mejora en ese nivel, en texto.
local function statText(weapon: any, kind: string, level: number): string
	if kind == "FireRate" then
		return `{Format.Fixed(WeaponDefinition.FireRateAt(weapon, level), 2)} s`
	elseif kind == "Reload" then
		if weapon._class == "SwordDefinition" then
			return `{Format.Short(SwordDefinition.StunChanceAt(weapon, level) * 100)}%`
		elseif weapon._class == "StaffDefinition" then
			return `{Format.Short(StaffDefinition.ManaRegenAt(weapon, level))}/s`
		end
		return `{Format.Fixed(WeaponDefinition.ReloadTimeAt(weapon, level), 2)} s`
	elseif kind == "Damage" then
		return tostring(WeaponDefinition.DamageAt(weapon, level))
	end
	local stacks = WeaponDefinition.BleedPerHitAt(weapon, level)
	return if stacks == 1 then "1 pila" else `{stacks} pilas`
end

function UpgradePreview.Of(weapon: any, kind: UpgradeType.UpgradeType, level: number): Preview
	local stat = WeaponDefinition.GetUpgrade(weapon, kind)
	local atMax = level >= stat.maxLevel
	return {
		Label = WeaponDefinition.UpgradeLabel(weapon, kind),
		Level = level,
		Max = stat.maxLevel,
		Price = if atMax then nil else UpgradeStat.PriceAt(stat, level),
		Now = statText(weapon, kind, level),
		Next = if atMax then nil else statText(weapon, kind, level + 1),
	}
end

return UpgradePreview
