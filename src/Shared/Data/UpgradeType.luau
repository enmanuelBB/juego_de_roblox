--!strict
-- Las cuatro mejoras de un arma. Traducido de Assets/Scripts/Core/Data/UpgradeType.cs (Unity).
-- En C# es un enum con valores 0 a 3; aquí cada tipo es su nombre, y `Order` da el orden de C#
-- (el del arreglo de niveles guardados).

export type UpgradeType = "FireRate" | "Reload" | "Damage" | "Bleed"

local UpgradeType = {
	FireRate = "FireRate" :: UpgradeType,
	Reload = "Reload" :: UpgradeType,
	Damage = "Damage" :: UpgradeType,
	Bleed = "Bleed" :: UpgradeType,
}

UpgradeType.Order =
	{ UpgradeType.FireRate, UpgradeType.Reload, UpgradeType.Damage, UpgradeType.Bleed } :: { UpgradeType }

UpgradeType.Count = #UpgradeType.Order

local DISPLAY_NAMES: { [UpgradeType]: string } = {
	FireRate = "Cadencia",
	Reload = "Recarga",
	Damage = "Daño",
	Bleed = "Sangrado",
}

function UpgradeType.DisplayName(kind: UpgradeType): string
	return DISPLAY_NAMES[kind] or kind
end

return UpgradeType
