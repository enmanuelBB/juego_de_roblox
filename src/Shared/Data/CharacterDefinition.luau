--!strict
-- Fórmulas de un personaje. Traducido de Assets/Scripts/Core/Data/CharacterDefinition.cs (Unity).
-- En los datos, `startingWeapons`, `abilities` y `skillTree` son ids (texto) de otros assets.

local GameData = require(script.Parent.GameData)
local WeaponDefinition = require(script.Parent.WeaponDefinition)

local CharacterDefinition = {}

-- True si alguna de sus armas hace sangrar (solo entonces tiene la mejora de nivel de sangrado).
function CharacterDefinition.AppliesBleed(character: any): boolean
	for _, weaponId in character.startingWeapons or {} do
		local weapon = GameData.Weapon(weaponId)
		if weapon and WeaponDefinition.AppliesBleed(weapon) then
			return true
		end
	end
	return false
end

return CharacterDefinition
