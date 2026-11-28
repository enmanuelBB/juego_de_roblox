--!strict
-- Acceso a los datos del juego convertidos de Unity (Generated/, ver tools/convertir_assets.py).
-- Las definiciones son tablas con los mismos campos que en C# (camelCase) y `_class` con el nombre de la clase.
-- Las fórmulas que en C# eran métodos de la definición están en los módulos *Definition de esta carpeta.

local Generated = script.Parent.Generated

local GameData = {}

GameData.Weapons = require(Generated.Weapons) :: { [string]: any }
GameData.Characters = require(Generated.Characters) :: { [string]: any }
GameData.Enemies = require(Generated.Enemies) :: { [string]: any }
GameData.Waves = require(Generated.Waves) :: { [string]: any }
GameData.Abilities = require(Generated.Abilities) :: { [string]: any }
GameData.SkillTrees = require(Generated.SkillTrees) :: { [string]: any }
GameData.PrestigeTrees = require(Generated.Prestige) :: { [string]: any }

local Defaults = require(Generated.Defaults) :: { [string]: { [string]: any } }

function GameData.Weapon(id: string): any
	return GameData.Weapons[id]
end

function GameData.Character(id: string): any
	return GameData.Characters[id]
end

function GameData.Enemy(id: string): any
	return GameData.Enemies[id]
end

function GameData.WaveSet(id: string): any
	return GameData.Waves[id]
end

function GameData.Ability(id: string): any
	return GameData.Abilities[id]
end

function GameData.SkillTree(id: string): any
	return GameData.SkillTrees[id]
end

function GameData.Prestige(id: string): any
	return GameData.PrestigeTrees[id]
end

local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, inner in value do
		copy[key] = deepCopy(inner)
	end
	return copy
end

-- Una definición nueva de la clase `className` con los valores iniciales de C# (como ScriptableObject.CreateInstance
-- o `new UpgradeStat()` en Unity) y los campos de `overrides` cambiados. Sirve para los tests y para crear datos en
-- tiempo de juego. Los campos de `overrides` reemplazan al valor inicial entero (también si es una tabla).
function GameData.New(className: string, overrides: { [string]: any }?): any
	local defaults = Defaults[className]
	if defaults == nil then
		error(`GameData.New: no hay valores iniciales para la clase "{className}"`, 2)
	end

	local instance = deepCopy(defaults)
	instance._class = className
	if overrides then
		for key, value in overrides do
			instance[key] = value
		end
	end
	return instance
end

return GameData
