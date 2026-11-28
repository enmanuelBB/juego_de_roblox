--!strict
-- Limpieza del perfil y revisión antes de guardar.
-- - Sanitize corrige valores imposibles (nivel 99, XP negativa, NaN, rangos de más, listas sin tope...). Equivale a
--   SaveMigrations.Validate de Unity, ampliado a la estructura de Roblox. Se corre al cargar y antes de cada guardado.
-- - CheckSerializable dice si una tabla se puede guardar en un DataStore (un solo valor malo hace fallar todo).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local GameData = require(Shared.Data.GameData)
local Progression = require(Shared.Rules.Progression)
local BoostRules = require(Shared.Rules.BoostRules)
local ProfileTemplate = require(script.Parent.ProfileTemplate)

local ProfileValidation = {}

local BIG = 1e15 -- tope de cualquier contador (muy por encima de lo que se puede juntar jugando)
local MAX_ID_LENGTH = 64
local MAX_LIST = 500

local function finite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) ~= math.huge
end

local function int(value: any, min: number, max: number, default: number): number
	if not finite(value) then
		return default
	end
	return math.clamp(math.floor(value), min, max)
end

local function nonNegative(value: any): number
	return if finite(value) and value > 0 then math.min(value, BIG) else 0
end

local function validString(value: any, maxLength: number): boolean
	if type(value) ~= "string" or #value > maxLength * 4 then
		return false
	end
	local length = utf8.len(value)
	return length ~= nil and length <= maxLength
end

local function str(value: any, default: string): string
	return if validString(value, MAX_ID_LENGTH) then value else default
end

-- Lista de textos válidos y sin repetir; si pasa del tope, se quedan los últimos.
local function stringList(list: any, maxCount: number): { string }
	local result, seen = {}, {}
	if type(list) == "table" then
		for _, value in ipairs(list) do
			if validString(value, MAX_ID_LENGTH) and not seen[value] then
				seen[value] = true
				table.insert(result, value)
			end
		end
	end
	while #result > maxCount do
		table.remove(result, 1)
	end
	return result
end

local function tableList(list: any, maxCount: number): { any }
	local result = {}
	if type(list) == "table" then
		for _, value in ipairs(list) do
			if type(value) == "table" then
				table.insert(result, value)
			end
		end
	end
	while #result > maxCount do
		table.remove(result, 1)
	end
	return result
end

local function flagMap(map: any): { [string]: boolean }
	local result = {}
	if type(map) == "table" then
		for key, value in map do
			if validString(key, MAX_ID_LENGTH) and value == true then
				result[key] = true
			end
		end
	end
	return result
end

local function numberMap(map: any, integer: boolean): { [string]: number }
	local result = {}
	if type(map) == "table" then
		for key, value in map do
			local amount = if integer then int(value, 0, BIG, 0) else nonNegative(value)
			if validString(key, MAX_ID_LENGTH) and amount > 0 then
				result[key] = amount
			end
		end
	end
	return result
end

local function sanitizeCharacter(id: string, character: any)
	character.obtainedAt = nonNegative(character.obtainedAt)
	character.obtainedBy = if ProfileTemplate.ObtainedBy[character.obtainedBy]
		then character.obtainedBy
		else "start"
	character.level = int(character.level, 1, Progression.MaxLevel, 1)
	character.xp = if character.level >= Progression.MaxLevel then 0 else int(character.xp, 0, BIG, 0)
	local ranks = {}
	for slot = 1, Progression.AbilitySlots do
		local list = character.abilityRanks
		ranks[slot] = int(if type(list) == "table" then list[slot] else nil, 0, Progression.MaxNormalRank, 0)
	end
	character.abilityRanks = ranks
	local definition = GameData.Character(id)
	if definition then
		Progression.ClampAbilityRanks(character, definition) -- las definitivas tienen 3 rangos, no 5
	end
	character.bleedLevel = int(character.bleedLevel, 1, Progression.MaxBleedLevel, 1)
	character.skillPoints = int(character.skillPoints, 0, BIG, 0)
	character.skillNodes = stringList(character.skillNodes, MAX_LIST)
	character.dupes = int(character.dupes, 0, ProfileTemplate.MaxDupes, 0)
	local skins = stringList(character.skins, MAX_LIST)
	if not table.find(skins, ProfileTemplate.DefaultSkin) then
		table.insert(skins, 1, ProfileTemplate.DefaultSkin)
	end
	character.skins = skins
	if not table.find(skins, character.selectedSkin) then
		character.selectedSkin = ProfileTemplate.DefaultSkin
	end
	character.useAvatar = character.useAvatar == true
	if type(character.equipment) ~= "table" then
		character.equipment = {}
	end
end

-- Corrige el perfil en el lugar. Supone que ya pasó por ProfileMigrations.Reconcile (todas las secciones existen).
function ProfileValidation.Sanitize(data: any)
	local account = data.account
	account.level = int(account.level, 1, BIG, 1)
	account.xp = int(account.xp, 0, BIG, 0)
	account.createdAt = nonNegative(account.createdAt)
	account.lastLoginAt = nonNegative(account.lastLoginAt)
	account.playSeconds = nonNegative(account.playSeconds)

	for key in data.currency do
		data.currency[key] = int(data.currency[key], 0, BIG, 0)
	end
	data.prestigeNodes = stringList(data.prestigeNodes, MAX_LIST)

	for id, character in data.characters do
		if validString(id, MAX_ID_LENGTH) and type(character) == "table" then
			sanitizeCharacter(id, character)
		else
			data.characters[id] = nil
		end
	end
	if type(data.selectedCharacter) ~= "string" or data.characters[data.selectedCharacter] == nil then
		data.selectedCharacter = ProfileTemplate.DefaultCharacter
	end

	local inventory = data.inventory
	inventory.materials = numberMap(inventory.materials, true)
	inventory.artifacts = tableList(inventory.artifacts, MAX_LIST)
	local nextUid = int(inventory.nextArtifactUid, 1, BIG, 1)
	for _, artifact in inventory.artifacts do
		if finite(artifact.uid) and artifact.uid >= nextUid then
			nextUid = math.floor(artifact.uid) + 1 -- un uid nunca se repite
		end
	end
	inventory.nextArtifactUid = nextUid

	local gacha = data.gacha
	gacha.characterPity = int(gacha.characterPity, 0, BIG, 0)
	gacha.skinPity = int(gacha.skinPity, 0, BIG, 0)
	gacha.skinTarget = str(gacha.skinTarget, "")
	gacha.totalPulls = int(gacha.totalPulls, 0, BIG, 0)
	gacha.history = tableList(gacha.history, ProfileTemplate.MaxGachaHistory)

	data.zones.defeatedMainBoss = flagMap(data.zones.defeatedMainBoss)
	data.records.overtimeSeconds = numberMap(data.records.overtimeSeconds, false)
	data.records.endlessRound = numberMap(data.records.endlessRound, true)
	data.firstClears = flagMap(data.firstClears)
	data.purchases = stringList(data.purchases, ProfileTemplate.MaxPurchases)

	local daily = data.daily
	daily.day = int(daily.day, 0, BIG, 0)
	daily.missions = tableList(daily.missions, MAX_LIST)
	daily.dailyModeDone = daily.dailyModeDone == true
	daily.playSeconds = nonNegative(daily.playSeconds)
	local claimed, seen = {}, {}
	for _, minute in if type(daily.playRewardsClaimed) == "table" then daily.playRewardsClaimed else {} do
		if finite(minute) and minute > 0 and not seen[minute] then
			seen[minute] = true
			table.insert(claimed, math.floor(minute))
		end
	end
	daily.playRewardsClaimed = claimed

	local weekly = data.weekly
	weekly.week = int(weekly.week, 0, BIG, 0)
	weekly.missions = tableList(weekly.missions, MAX_LIST)
	weekly.weeklyModeClaimed = weekly.weeklyModeClaimed == true

	local boosts = {}
	for _, boost in tableList(data.boosts, MAX_LIST) do
		if BoostRules.Kinds[boost.kind] and finite(boost.multiplier) and boost.multiplier > 1 then
			local seconds = nonNegative(boost.remainingSeconds)
			if seconds > 0 then
				table.insert(
					boosts,
					{ kind = boost.kind, multiplier = boost.multiplier, remainingSeconds = seconds }
				)
			end
		end
	end
	data.boosts = boosts
end

local MAX_DEPTH = 30

local function check(value: any, path: string, depth: number, seen: { [any]: boolean }): (boolean, string)
	local kind = type(value)
	if kind == "boolean" then
		return true, ""
	elseif kind == "number" then
		return finite(value), `{path}: número no finito`
	elseif kind == "string" then
		return utf8.len(value) ~= nil, `{path}: texto UTF-8 inválido`
	elseif kind ~= "table" then
		return false, `{path}: tipo {kind} no se puede guardar`
	end
	if seen[value] then
		return false, `{path}: tabla repetida o cíclica`
	end
	if depth > MAX_DEPTH then
		return false, `{path}: demasiado anidado`
	end
	seen[value] = true
	local count, hasString, hasNumber = 0, false, false
	for key, child in value do
		count += 1
		if type(key) == "string" then
			hasString = true
		elseif type(key) == "number" then
			hasNumber = true
		else
			return false, `{path}: clave de tipo {type(key)}`
		end
		local ok, problem = check(child, `{path}.{key}`, depth + 1, seen)
		if not ok then
			return false, problem
		end
	end
	if hasString and hasNumber then
		return false, `{path}: mezcla claves de texto y números`
	end
	if hasNumber and count ~= #value then
		return false, `{path}: lista con huecos`
	end
	return true, ""
end

-- Devuelve si el valor se puede guardar y, si no, dónde está el problema ("perfil.currency.gems: número no finito").
function ProfileValidation.CheckSerializable(value: any): (boolean, string)
	return check(value, "perfil", 0, {})
end

return ProfileValidation
