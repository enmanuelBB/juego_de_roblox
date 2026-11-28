--!strict
-- Fórmulas de un personaje. Traducido de Assets/Scripts/Core/Data/CharacterDefinition.cs (Unity).
-- En los datos, `startingWeapons`, `abilities` y `skillTree` son ids (texto) de otros assets.

local GameData = require(script.Parent.GameData)
local WeaponDefinition = require(script.Parent.WeaponDefinition)

local CharacterDefinition = {}

-- True si alguna de sus armas hace sangrar (solo entonces tiene la mejora de nivel de sangrado).
function CharacterDefinition.AppliesBleed(character: any): boolean
	for _, entry in character.startingWeapons or {} do
		-- En los datos son ids; también se aceptan las definiciones mismas (tablas), como las que arman los tests.
		local weapon = if type(entry) == "string" then GameData.Weapon(entry) else entry
		if weapon and WeaponDefinition.AppliesBleed(weapon) then
			return true
		end
	end
	return false
end

return CharacterDefinition
