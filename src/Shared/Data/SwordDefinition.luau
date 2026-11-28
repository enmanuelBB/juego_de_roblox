--!strict
-- Fórmulas propias de la espada del espadachín. Traducido de Assets/Scripts/Core/Data/SwordDefinition.cs (Unity).
-- Usa los mismos 3 espacios de mejora que las armas, con otro significado:
--   Cadencia (FireRate): segundos entre golpes (lento al inicio, baja con la mejora).
--   Aturdir (Reload): probabilidad de aturdir a cada enemigo golpeado (+step por nivel).
--   Daño (Damage): suma daño por nivel.
-- Las fórmulas comunes (cadencia, daño, nombres de las mejoras) están en WeaponDefinition.

local SwordDefinition = {}

-- Probabilidad de aturdir (0 a 1) con el nivel de Aturdir y el bono del árbol.
function SwordDefinition.StunChanceAt(sword: any, level: number, treeBonus: number?): number
	return math.clamp(level * sword.reloadUpgrade.step + (treeBonus or 0), 0, sword.stunChanceCap)
end

return SwordDefinition
