--!strict
-- Lo que una partida escribe en el perfil (D61, fase 4). Nuevo en Roblox, no viene de Unity.
-- - Vencer al jefe principal de una zona (ronda 15) la marca como vencida, y eso desbloquea la siguiente
--   (Zones.IsUnlocked).
-- - Al terminar: en Normal, el récord de segundos aguantados en el tiempo extra; en Endless, el de la ronda
--   alcanzada. Solo se escribe si mejora. Los demás modos no guardan récord.
-- Usa la forma del perfil de Server/Save/ProfileTemplate (zones.defeatedMainBoss, firstClears, records.*).

local RunRecords = {}

local function tableIn(parent: any, key: string): any
	local child = parent[key]
	if type(child) ~= "table" then
		child = {}
		parent[key] = child
	end
	return child
end

-- True si cambió algo (la primera vez que vence a ese jefe).
function RunRecords.MainBossDefeated(save: any?, zone: string): boolean
	if save == nil then
		return false
	end
	local defeated = tableIn(tableIn(save, "zones"), "defeatedMainBoss")
	if defeated[zone] == true then
		return false
	end
	defeated[zone] = true
	tableIn(save, "firstClears")[zone] = true
	return true
end

-- True si el récord mejoró.
function RunRecords.Finish(
	save: any?,
	mode: string,
	zone: string,
	overtimeSeconds: number,
	endlessRound: number
): boolean
	if save == nil then
		return false
	end
	local field, value
	if mode == "Normal" then
		field, value = "overtimeSeconds", math.floor(math.max(0, overtimeSeconds))
	elseif mode == "Endless" then
		field, value = "endlessRound", math.floor(math.max(0, endlessRound))
	else
		return false
	end
	local records = tableIn(tableIn(save, "records"), field)
	local previous = records[zone]
	if type(previous) == "number" and previous >= value then
		return false
	end
	records[zone] = value
	return true
end

return RunRecords
