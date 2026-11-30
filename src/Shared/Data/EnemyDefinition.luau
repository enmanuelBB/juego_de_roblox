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

-- Tamaño en Roblox (nuevo, no viene de Unity; escala del prototipo de horda de la fase 2). Un solo lugar para el
-- servidor (impactos, golpes) y el cliente (dibujo, apuntar). En metros: pasar a studs con Units.ToStuds.
function EnemyDefinition.BodyScale(enemy: any): number
	return if enemy.tier == "Boss" then 2 elseif enemy.tier == "MiniBoss" then 1.5 else 1
end

function EnemyDefinition.BodySizeMeters(enemy: any): Vector3
	return Vector3.new(1, 1.6, 1) * EnemyDefinition.BodyScale(enemy)
end

-- Radio de la esfera de impacto (centrada en el cuerpo): la mitad del alto.
function EnemyDefinition.HitRadiusMeters(enemy: any): number
	return 0.8 * EnemyDefinition.BodyScale(enemy)
end

return EnemyDefinition
