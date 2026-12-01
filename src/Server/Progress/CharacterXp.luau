--!strict
-- Nivel permanente de cada personaje (fase 6, proyecto 2). La XP que el jugador gana en la partida suma también al
-- personaje que está usando (curva de Unity, Progression.AddXp, tope 30), y cada nivel nuevo da puntos para su árbol
-- (decisión del usuario del 2026-12-01: el nivel permanente da puntos de árbol; 8 por nivel, RunLevel), con el tope
-- de lo que falta comprar (SkillTreeRules.AddPointsCapped, como en Unity). Se guarda en el perfil (ProfileStore).
-- Atributos del jugador: NivelPersonaje, XpPersonaje, XpPersonajeSiguiente, PuntosArbol.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared.Data.GameData)
local Progression = require(Shared.Rules.Progression)
local SkillTreeRules = require(Shared.Rules.SkillTreeRules)
local PrestigeRules = require(Shared.Rules.PrestigeRules)
local RunLevel = require(Shared.Rules.RunLevel)

local Server = script.Parent.Parent
local PlayerData = require(Server.Save.PlayerData)
local RoundService = require(Server.Round.RoundService)
local RunProgress = require(Server.Run.RunProgress)

local CharacterXp = {}

type RunRecord = { CharacterId: string, From: number, TreePoints: number }

local runs: { [Player]: RunRecord } = {}

local function characterSave(player: Player): (any?, string?)
	local data = PlayerData.Get(player)
	local id = player:GetAttribute("Personaje")
	if data == nil or type(id) ~= "string" or data.characters == nil then
		return nil, nil
	end
	return data.characters[id], id
end

local function prestigeLevel(player: Player): number
	local data = PlayerData.Get(player)
	local tree = GameData.Prestige("prestige_tree")
	return if data and tree then PrestigeRules.Level(tree, data.prestigeNodes) else 0
end

local function publish(player: Player)
	local save = characterSave(player)
	if save == nil then
		return
	end
	player:SetAttribute("NivelPersonaje", save.level)
	player:SetAttribute("XpPersonaje", save.xp)
	player:SetAttribute(
		"XpPersonajeSiguiente",
		if save.level >= Progression.MaxLevel then 0 else Progression.XpForNextLevel(save.level)
	)
	player:SetAttribute("PuntosArbol", save.skillPoints or 0)
end

-- Lo de esta partida con el personaje actual (para el resumen); empieza de nuevo al cambiar de personaje.
local function runOf(player: Player): RunRecord?
	local save, id = characterSave(player)
	if save == nil or id == nil then
		return nil
	end
	local run = runs[player]
	if run == nil or run.CharacterId ~= id then
		run = { CharacterId = id, From = save.level, TreePoints = 0 }
		runs[player] = run
	end
	return run
end

local function onXp(player: Player, amount: number)
	local save, id = characterSave(player)
	local run = runOf(player)
	if save == nil or id == nil or run == nil then
		return
	end
	local levels = Progression.AddXp(save, amount)
	if levels > 0 then
		local character = GameData.Character(id)
		local tree = character and character.skillTree and GameData.SkillTree(character.skillTree)
		if tree then
			save.skillPoints = save.skillPoints or 0
			run.TreePoints += SkillTreeRules.AddPointsCapped(
				tree,
				save,
				levels * RunLevel.TreePointsPerCharacterLevel,
				prestigeLevel(player)
			)
		end
	end
	publish(player)
end

-- Para el resumen del Game Over: nivel del personaje al empezar y ahora, y los puntos de árbol ganados.
function CharacterXp.Summary(player: Player): { [string]: any }
	local save = characterSave(player)
	local run = runOf(player)
	return {
		charLevelFrom = if run then run.From else nil,
		charLevelTo = if save then save.level else nil,
		treePoints = if run then run.TreePoints else 0,
	}
end

function CharacterXp.Start()
	RunProgress.XpGained:Connect(onXp)
	RoundService.Restarted:Connect(function()
		table.clear(runs)
	end)
	local function watch(player: Player)
		player:GetAttributeChangedSignal("Personaje"):Connect(function()
			publish(player)
		end)
		publish(player)
	end
	PlayerData.Loaded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		runs[player] = nil
	end)
end

return CharacterXp
