--!strict
-- Qué trae cada ronda de una partida de Roblox: enemigos, vida, jefe y si es la última. Decisión D61 de
-- notas/DECISIONES.md del repo de Unity (no viene de Unity).
-- Usa WaveBuilder (traducido de Unity) solo para la composición de enemigos del set de oleadas de la zona; la vida,
-- los jefes y el final salen de la zona y del modo de juego.

local Data = script.Parent.Parent.Data
local GameData = require(Data.GameData)
local GameModes = require(Data.GameModes)
local Zones = require(Data.Zones)
local WaveBuilder = require(script.Parent.WaveBuilder)

-- Multiplicadores que cambian una partida (condiciones del diario, mejoras del semanal...). Todos valen 1 por defecto.
export type Modifiers = {
	enemyHealth: number,
	enemyDamage: number,
	playerDamage: number,
	goldPerKill: number,
	enemySpeed: number,
}

export type Context = {
	Mode: string, -- id de GameModes
	Zone: string, -- id de Zones
	Players: number, -- jugadores en el grupo (1 a 4)
	Modifiers: { { [string]: number } }, -- se multiplican entre sí; los que no traen un campo lo dejan igual
}

export type RoundPlan = {
	Groups: { WaveBuilder.WaveGroup },
	SpawnInterval: number,
	HealthScale: number, -- multiplicador de la vida de los enemigos (ronda × zona × jugadores × modificadores)
	Boss: string?, -- jefe de esta ronda, o nil
	IsMainBoss: boolean,
	IsFinalRound: boolean,
	Modifiers: Modifiers,
}

local RoundPlanner = {}

local MODIFIER_KEYS = { "enemyHealth", "enemyDamage", "playerDamage", "goldPerKill", "enemySpeed" }

local function modeOf(context: Context): GameModes.GameMode
	local mode = GameModes.Get(context.Mode)
	if mode == nil then
		error(`RoundPlanner: no existe el modo "{context.Mode}"`, 3)
	end
	return mode
end

local function zoneOf(context: Context): Zones.Zone
	local zone = Zones.Get(context.Zone)
	if zone == nil then
		error(`RoundPlanner: no existe la zona "{context.Zone}"`, 3)
	end
	return zone
end

-- Junta varios modificadores en uno (se multiplican).
function RoundPlanner.CombineModifiers(list: { { [string]: number } }): Modifiers
	local combined = {} :: { [string]: number }
	for _, key in MODIFIER_KEYS do
		combined[key] = 1
	end
	for _, modifier in list do
		for _, key in MODIFIER_KEYS do
			local value = modifier[key]
			if value ~= nil then
				combined[key] *= value
			end
		end
	end
	return (combined :: any) :: Modifiers
end

-- Multiplicador de la vida de los enemigos en esta ronda (desde 1): crece de forma exponencial con las rondas, y se
-- multiplica por la zona, los jugadores extra y los modificadores.
function RoundPlanner.HealthScale(context: Context, round: number): number
	local mode = modeOf(context)
	local zone = zoneOf(context)
	local players = 1 + GameModes.ExtraPlayerHealth * (math.max(1, context.Players) - 1)
	local modifiers = RoundPlanner.CombineModifiers(context.Modifiers)
	return mode.healthGrowth ^ (math.max(1, round) - 1)
		* zone.healthMultiplier
		* players
		* modifiers.enemyHealth
end

-- Tiempo extra (después del jefe principal): la vida crece un 25% cada 15 segundos, de forma pareja.
function RoundPlanner.OvertimeMultiplier(secondsInOvertime: number): number
	return GameModes.OvertimeGrowth ^ (math.max(0, secondsInOvertime) / GameModes.OvertimeStepSeconds)
end

function RoundPlanner.HasOvertime(context: Context): boolean
	return modeOf(context).overtime
end

function RoundPlanner.IsFinalRound(context: Context, round: number): boolean
	local finalRound = modeOf(context).finalRound
	return finalRound ~= nil and round == finalRound
end

-- Jefe de la ronda, o nil. Los 3 jefes de la zona salen en las rondas 5, 10 y 15; en el endless se repiten cada 15.
function RoundPlanner.BossFor(context: Context, round: number): string?
	local mode = modeOf(context)
	local zone = zoneOf(context)
	if mode.finalRound ~= nil and round > mode.finalRound then
		return nil
	end
	local inCycle = (round - 1) % GameModes.MainBossRound + 1
	return zone.bosses[inCycle]
end

-- Reparte el tope de enemigos entre los grupos, en proporción, sin pasarse.
local function capGroups(groups: { WaveBuilder.WaveGroup }, cap: number)
	local sum = 0
	for _, group in groups do
		sum += group.Count
	end
	if sum <= cap then
		return
	end
	local assigned = 0
	for _, group in groups do
		group.Count = math.floor(group.Count * cap / sum)
		assigned += group.Count
	end
	local index = 1
	while assigned < cap and #groups > 0 do -- lo que sobró por redondear, de a uno
		groups[index].Count += 1
		assigned += 1
		index = index % #groups + 1
	end
end

function RoundPlanner.Build(context: Context, round: number): RoundPlan
	local mode = modeOf(context)
	local zone = zoneOf(context)
	local waves = WaveBuilder.Build(GameData.WaveSet(zone.waveSet), round)

	local enemyScale = 1 + GameModes.ExtraPlayerEnemies * (math.max(1, context.Players) - 1)
	local groups: { WaveBuilder.WaveGroup } = {}
	for _, group in waves.Groups do
		table.insert(groups, { Enemy = group.Enemy, Count = math.floor(group.Count * enemyScale + 0.5) })
	end
	capGroups(groups, GameModes.MaxEnemiesPerRound)

	local boss = RoundPlanner.BossFor(context, round)
	local inCycle = (round - 1) % GameModes.MainBossRound + 1
	return {
		Groups = groups,
		SpawnInterval = waves.SpawnInterval,
		HealthScale = RoundPlanner.HealthScale(context, round),
		Boss = boss,
		IsMainBoss = boss ~= nil and inCycle == GameModes.MainBossRound,
		IsFinalRound = mode.finalRound ~= nil and round == mode.finalRound,
		Modifiers = RoundPlanner.CombineModifiers(context.Modifiers),
	}
end

return RoundPlanner
