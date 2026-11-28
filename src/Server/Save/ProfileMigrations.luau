--!strict
-- Migraciones del perfil y completado de campos que falten.
-- - Migrate: lleva un perfil de una versión vieja a la actual, paso por paso. Si el perfil es de una versión MÁS
--   NUEVA que la de este servidor (un servidor viejo mientras se publica una actualización) no lo toca y avisa.
-- - Reconcile: agrega lo que le falte respecto a la plantilla (copias nuevas, nunca tablas compartidas) y reemplaza
--   los valores de tipo equivocado. No borra nada que la plantilla no tenga.

local ProfileTemplate = require(script.Parent.ProfileTemplate)

local ProfileMigrations = {}

-- Steps[v] convierte un perfil de la versión v a la v + 1. Ejemplo para cuando exista la versión 2:
--   Steps[1] = function(data) data.currency.tickets = 0 end
ProfileMigrations.Steps = {} :: { [number]: (data: any) -> () }

local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for k, v in value do
		copy[k] = deepCopy(v)
	end
	return copy
end
ProfileMigrations.DeepCopy = deepCopy

-- Devuelve ok y el motivo: "None", "TooNew" (versión desconocida, más nueva) o "MissingStep".
function ProfileMigrations.Migrate(data: any, current: number?): (boolean, string)
	local target = current or ProfileTemplate.Version
	local version = if type(data.version) == "number" then data.version else 1
	if version > target then
		return false, "TooNew"
	end
	while version < target do
		local step = ProfileMigrations.Steps[version]
		if not step then
			return false, "MissingStep"
		end
		step(data)
		version += 1
		data.version = version
	end
	data.version = target
	return true, "None"
end

local function reconcileTable(target: any, template: any)
	for key, value in template do
		local existing = target[key]
		if existing == nil or type(existing) ~= type(value) then
			target[key] = deepCopy(value)
		elseif type(value) == "table" then
			reconcileTable(existing, value)
		end
	end
end
ProfileMigrations.ReconcileTable = reconcileTable

-- Completa el perfil con la plantilla. Cada personaje (también los conseguidos después, que la plantilla no tiene)
-- se completa con la plantilla de personaje.
function ProfileMigrations.Reconcile(data: any, now: number)
	reconcileTable(data, ProfileTemplate.New(now))
	local characterTemplate = ProfileTemplate.NewCharacter(now, "start")
	for _, character in data.characters do
		if type(character) == "table" then
			reconcileTable(character, characterTemplate)
		end
	end
end

return ProfileMigrations
