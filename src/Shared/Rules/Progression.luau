--!strict
-- Reglas de experiencia, nivel y puntos de personaje. Cada personaje lleva su propia experiencia, nivel, rangos de
-- habilidad y nivel de sangrado. Traducido de Assets/Scripts/Core/Data/Progression.cs (Unity).
-- `save` es el progreso de un personaje: { level, xp, abilityRanks = { Q, E, F }, bleedLevel } (la forma del guardado
-- de Unity; el bloque 6 rediseña el guardado de Roblox). Las casillas de habilidad van de 1 (Q) a 3 (F).
-- `character` son los datos del personaje (GameData.Character): sus `abilities` son ids de GameData.Ability.
-- Motivos de bloqueo (texto): "None", "NoPoints", "LevelTooLow", "MaxRank".

local Mathf = require(script.Parent.Parent.Util.Mathf)
local Data = script.Parent.Parent.Data
local GameData = require(Data.GameData)
local CharacterDefinition = require(Data.CharacterDefinition)

local Progression = {}

Progression.MaxLevel = 30
Progression.MaxBleedLevel = 15
Progression.AbilitySlots = 3
Progression.MaxNormalRank = 5
Progression.MaxUltimateRank = 3

-- Experiencia que hace falta para pasar del nivel indicado al siguiente: 100 x nivel^1,5.
function Progression.XpForNextLevel(level: number): number
	return Mathf.RoundToInt(100 * math.max(1, level) ^ 1.5)
end

-- Experiencia extra por completar una oleada.
function Progression.WaveBonusXp(wave: number): number
	return 10 + 5 * math.max(1, wave)
end

-- Suma experiencia al personaje y sube de nivel las veces que haga falta. Devuelve cuántos niveles subió.
function Progression.AddXp(save: any, amount: number): number
	if amount <= 0 or save.level >= Progression.MaxLevel then
		return 0
	end
	local gained = 0
	save.xp += amount
	while save.level < Progression.MaxLevel and save.xp >= Progression.XpForNextLevel(save.level) do
		save.xp -= Progression.XpForNextLevel(save.level)
		save.level += 1
		gained += 1
	end
	if save.level >= Progression.MaxLevel then
		save.xp = 0
	end
	return gained
end

-- Las definitivas (la del vampiro, la armadura del espadachín y el pulso de maná de la maga) llegan a rango 3 y se
-- desbloquean en los niveles 6, 12 y 18.
function Progression.IsUltimate(kind: string): boolean
	return kind == "Ultimate" or kind == "Berserk" or kind == "ManaPulse"
end

function Progression.MaxRank(kind: string): number
	return if Progression.IsUltimate(kind) then Progression.MaxUltimateRank else Progression.MaxNormalRank
end

-- Rango máximo que permite el nivel del personaje. Normales: hasta 5 con tope ceil(nivel/2). Definitiva: niveles 6,
-- 12 y 18.
function Progression.RankCapForLevel(kind: string, level: number): number
	if Progression.IsUltimate(kind) then
		return if level >= 18 then 3 elseif level >= 12 then 2 elseif level >= 6 then 1 else 0
	end
	return math.min(Progression.MaxNormalRank, (math.max(1, level) + 1) // 2)
end

-- Las habilidades del personaje, en orden de casilla. En los datos son ids (los que no existen quedan en nil); también
-- se aceptan las definiciones mismas (tablas), como las que arman los tests.
local function abilitiesOf(character: any): { any }
	local list = {}
	for slot, entry in character.abilities or {} do
		list[slot] = if type(entry) == "string" then GameData.Ability(entry) else entry
	end
	return list
end

-- Baja al máximo permitido los rangos guardados que lo superan. Solo mira las casillas que el personaje tiene.
-- Devuelve true si cambió algo. Los puntos de más vuelven solos (los disponibles se calculan restando los rangos).
function Progression.ClampAbilityRanks(save: any, character: any): boolean
	if save == nil or save.abilityRanks == nil or character == nil or character.abilities == nil then
		return false
	end
	local changed = false
	for slot, ability in abilitiesOf(character) do
		if ability and save.abilityRanks[slot] ~= nil then
			local max = Progression.MaxRank(ability.kind)
			if save.abilityRanks[slot] > max then
				save.abilityRanks[slot] = max
				changed = true
			end
		end
	end
	return changed
end

-- Puntos ya gastados: uno por rango de habilidad y por cada nivel de sangrado sobre el 1.º (gratis).
function Progression.SpentPoints(save: any): number
	local spent = save.bleedLevel - 1
	for _, rank in save.abilityRanks do
		spent += rank
	end
	return spent
end

-- Un punto por nivel, menos los gastados.
function Progression.PointsAvailable(save: any): number
	return math.max(0, save.level - Progression.SpentPoints(save))
end

-- Puntos que faltan para tener todo: los rangos que quedan de cada habilidad y el sangrado (si el personaje sangra).
function Progression.RemainingCost(save: any, character: any): number
	if save == nil or character == nil then
		return 0
	end
	local total = 0
	if save.abilityRanks ~= nil then
		for slot, ability in abilitiesOf(character) do
			if ability and save.abilityRanks[slot] ~= nil then
				total += math.max(0, Progression.MaxRank(ability.kind) - save.abilityRanks[slot])
			end
		end
	end
	if CharacterDefinition.AppliesBleed(character) then
		total += math.max(0, Progression.MaxBleedLevel - save.bleedLevel)
	end
	return total
end

-- Los puntos que se muestran: nunca más de los que faltan para tener todo.
function Progression.UsablePoints(save: any, character: any): number
	return math.min(Progression.PointsAvailable(save), Progression.RemainingCost(save, character))
end

-- True si los puntos ya alcanzan para todo lo que queda (o no queda nada): se muestra "Puntos máximos".
function Progression.PointsAtMax(save: any, character: any): boolean
	return save ~= nil and Progression.PointsAvailable(save) >= Progression.RemainingCost(save, character)
end

function Progression.CanUpgradeAbility(save: any, slot: number, kind: string): string
	local rank = save.abilityRanks[slot]
	if rank >= Progression.MaxRank(kind) then
		return "MaxRank"
	end
	if rank >= Progression.RankCapForLevel(kind, save.level) then
		return "LevelTooLow"
	end
	if Progression.PointsAvailable(save) <= 0 then
		return "NoPoints"
	end
	return "None"
end

function Progression.TryUpgradeAbility(save: any, slot: number, kind: string): boolean
	if Progression.CanUpgradeAbility(save, slot, kind) ~= "None" then
		return false
	end
	save.abilityRanks[slot] += 1
	return true
end

function Progression.CanUpgradeBleed(save: any): string
	if save.bleedLevel >= Progression.MaxBleedLevel then
		return "MaxRank"
	end
	if Progression.PointsAvailable(save) <= 0 then
		return "NoPoints"
	end
	return "None"
end

function Progression.TryUpgradeBleed(save: any): boolean
	if Progression.CanUpgradeBleed(save) ~= "None" then
		return false
	end
	save.bleedLevel += 1
	return true
end

-- Nivel mínimo del personaje para tener el rango indicado (para el aviso "Requiere nivel N").
function Progression.LevelRequiredForRank(kind: string, rank: number): number
	for level = 1, Progression.MaxLevel do
		if Progression.RankCapForLevel(kind, level) >= rank then
			return level
		end
	end
	return Progression.MaxLevel
end

return Progression
