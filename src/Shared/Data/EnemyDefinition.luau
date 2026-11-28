--!strict
-- Fórmulas de un tipo de enemigo. Traducido de Assets/Scripts/Core/Data/EnemyDefinition.cs (Unity).

local EnemyDefinition = {}

-- Minijefe o jefe. (`isBoss` es el campo viejo, que se sigue respetando.)
function EnemyDefinition.IsBoss(enemy: any): boolean
	return enemy.tier ~= "Normal" or enemy.isBoss == true
end

-- Vuela: ni trepa ni sirve de apoyo.
function EnemyDefinition.Flies(enemy: any): boolean
	return enemy.flyHeight > 0
end

return EnemyDefinition
