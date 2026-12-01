--!strict
-- Progreso de la partida de cada jugador (fase 6, proyecto 2): nivel de partida estilo LoL, XP, puntos y rangos de
-- Q/E/F y del sangrado (decisión del usuario del 2026-12-01: las habilidades se desbloquean y suben dentro de la
-- partida). Empieza en nivel 1 con todo bloqueado y vuelve a empezar al reiniciar o al cambiar de personaje. La XP
-- de cada muerte (`xpReward`) y de cada ronda superada (`WaveBonusXp`) va a todos los de pie, como el oro.
-- Las reglas son las de Progression (Unity) con la curva de RunLevel. Lo permanente (nivel del personaje) lo suma
-- CharacterXp escuchando XpGained.
-- Atributos del jugador: NivelPartida, XpPartida, XpPartidaSiguiente, PuntosPartida, NivelSangrado.
-- Solo en Studio: workspace.RangosDePrueba ("q,e,f") fija los rangos al empezar la partida.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared.Data.GameData)
local CharacterDefinition = require(Shared.Data.CharacterDefinition)
local Progression = require(Shared.Rules.Progression)
local RunLevel = require(Shared.Rules.RunLevel)
local Signal = require(ReplicatedStorage.Packages.Signal)

local Server = script.Parent.Parent
local EnemyService = require(Server.Enemies.EnemyService)
local RoundService = require(Server.Round.RoundService)

local RunProgress = {}

-- RanksChanged(player): cambiaron los rangos o el sangrado (para rehacer el kit).
RunProgress.RanksChanged = Signal.new()
-- XpGained(player, amount): el jugador ganó XP en la partida (para el nivel permanente).
RunProgress.XpGained = Signal.new()

local states: { [Player]: RunLevel.RunState } = {}
local earned: { [Player]: number } = {}
local standing: () -> { Player } = function()
	return {}
end

local function publish(player: Player)
	local state = states[player]
	if state == nil then
		return
	end
	player:SetAttribute("NivelPartida", state.level)
	player:SetAttribute("XpPartida", state.xp)
	player:SetAttribute(
		"XpPartidaSiguiente",
		if state.level >= RunLevel.MaxLevel then 0 else RunLevel.XpForNextLevel(state.level)
	)
	player:SetAttribute("PuntosPartida", Progression.PointsAvailable(state))
	player:SetAttribute("NivelSangrado", state.bleedLevel)
end

-- Solo en Studio: RangosDePrueba fija los rangos al empezar (para probar sin subir de nivel).
local function applyTestRanks(state: RunLevel.RunState)
	if not RunService:IsStudio() then
		return
	end
	local testRanks = workspace:GetAttribute("RangosDePrueba")
	if type(testRanks) ~= "string" then
		return
	end
	local slot = 0
	for value in string.gmatch(testRanks, "[^,]+") do
		slot += 1
		local rank = tonumber(value)
		if slot <= 3 and rank then
			state.abilityRanks[slot] = math.clamp(math.floor(rank), 0, Progression.MaxNormalRank)
		end
	end
	local testBleed = workspace:GetAttribute("NivelSangradoDePrueba")
	if type(testBleed) == "number" then
		state.bleedLevel = math.clamp(math.floor(testBleed), 1, Progression.MaxBleedLevel)
	end
end

function RunProgress.Get(player: Player): RunLevel.RunState
	local state = states[player]
	if state == nil then
		state = RunLevel.New()
		applyTestRanks(state)
		states[player] = state
		earned[player] = 0
		publish(player)
	end
	return state
end

-- XP ganada en esta partida (para el resumen).
function RunProgress.Earned(player: Player): number
	return earned[player] or 0
end

-- Vuelve a empezar la partida del jugador (al cambiar de personaje).
function RunProgress.Reset(player: Player)
	states[player] = nil
	RunProgress.Get(player)
end

function RunProgress.ResetAll()
	for _, player in Players:GetPlayers() do
		RunProgress.Reset(player)
	end
end

function RunProgress.AddXp(player: Player, amount: number)
	if amount <= 0 then
		return
	end
	local state = RunProgress.Get(player)
	RunLevel.AddXp(state, amount)
	earned[player] = (earned[player] or 0) + amount
	publish(player)
	RunProgress.XpGained:Fire(player, amount)
end

-- Gasta un punto en Q, E, F (1, 2, 3) o el sangrado ("bleed"), con las reglas de Progression. True si lo gastó.
function RunProgress.TrySpend(player: Player, target: any, characterId: string): boolean
	local state = RunProgress.Get(player)
	local character = GameData.Character(characterId)
	if character == nil then
		return false
	end
	local ok = false
	if target == "bleed" then
		ok = CharacterDefinition.AppliesBleed(character) and Progression.TryUpgradeBleed(state)
	elseif type(target) == "number" and target == math.floor(target) and target >= 1 and target <= 3 then
		local abilityId = character.abilities[target]
		local ability = abilityId and GameData.Ability(abilityId)
		ok = ability ~= nil and Progression.TryUpgradeAbility(state, target, ability.kind)
	end
	if ok then
		publish(player)
		RunProgress.RanksChanged:Fire(player)
	end
	return ok
end

-- Quién gana la XP: los jugadores de pie (PlayerCombat se lo pasa).
function RunProgress.SetStanding(fn: () -> { Player })
	standing = fn
end

function RunProgress.Start()
	EnemyService.Died:Connect(function(_id: number, def: any)
		local xp = def.xpReward or 0
		for _, player in standing() do
			RunProgress.AddXp(player, xp)
		end
	end)
	RoundService.RoundCleared:Connect(function(round: number)
		local xp = Progression.WaveBonusXp(round)
		for _, player in standing() do
			RunProgress.AddXp(player, xp)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
		earned[player] = nil
	end)
end

return RunProgress
