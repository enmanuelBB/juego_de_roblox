--!strict
-- Lo que pasó durante una partida (desde que empieza la primera oleada hasta que se pierde). Se va llenando con los
-- eventos del juego y al terminar alimenta la pantalla de resumen. Traducido de Assets/Scripts/Core/Data/RunStats.cs
-- (Unity), que también define RunSummaryFormat (los textos del resumen).
-- En Roblox cada jugador del grupo lleva su propio RunStats (en el servidor).

local RunStats = {}
RunStats.__index = RunStats

export type RunStats = typeof(setmetatable(
	{} :: {
		_startedAt: number,
		StartLevel: number,
		EndLevel: number,
		WaveReached: number,
		EnemiesKilled: number,
		MoneyGained: number,
		XpGained: number,
		SkillPointsGained: number,
		PointsAvailable: number,
		SecondsSurvived: number,
	},
	RunStats
))

function RunStats.new(): RunStats
	return setmetatable({
		_startedAt = 0,
		StartLevel = 1,
		EndLevel = 1,
		WaveReached = 0,
		EnemiesKilled = 0,
		MoneyGained = 0,
		XpGained = 0,
		SkillPointsGained = 0,
		PointsAvailable = 0,
		SecondsSurvived = 0,
	}, RunStats)
end

-- Niveles que subió el personaje en la partida (nunca negativo).
function RunStats.LevelsGained(self: RunStats): number
	return math.max(0, self.EndLevel - self.StartLevel)
end

-- Empieza una partida nueva: borra todo y recuerda el nivel inicial y el momento.
function RunStats.Begin(self: RunStats, level: number, now: number)
	self.StartLevel = math.max(1, level)
	self.EndLevel = self.StartLevel
	self._startedAt = now
	self.WaveReached = 0
	self.EnemiesKilled = 0
	self.MoneyGained = 0
	self.XpGained = 0
	self.SkillPointsGained = 0
	self.PointsAvailable = 0
	self.SecondsSurvived = 0
end

function RunStats.WaveStarted(self: RunStats, wave: number)
	self.WaveReached = math.max(self.WaveReached, wave)
end

function RunStats.EnemyKilled(self: RunStats)
	self.EnemiesKilled += 1
end

function RunStats.MoneyEarned(self: RunStats, amount: number)
	if amount > 0 then
		self.MoneyGained += amount
	end
end

function RunStats.XpEarned(self: RunStats, amount: number)
	if amount > 0 then
		self.XpGained += amount
	end
end

function RunStats.SkillPointsEarned(self: RunStats, amount: number)
	if amount > 0 then
		self.SkillPointsGained += amount
	end
end

-- Cierra la partida con el nivel y los puntos sin gastar que tiene el personaje en ese momento.
function RunStats.Finish(self: RunStats, level: number, pointsAvailable: number, now: number)
	self.EndLevel = math.max(1, level)
	self.PointsAvailable = math.max(0, pointsAvailable)
	self.SecondsSurvived = math.max(0, now - self._startedAt)
end

-- Textos del resumen.
local Format = {}

-- Minutos y segundos: 75 s = "1:15". Más de 60 minutos sigue contando minutos.
function Format.Duration(seconds: number): string
	local total = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", total // 60, total % 60)
end

-- "El vampiro: sube del nivel 4 al 6", o solo "El vampiro: nivel 4" si no subió.
function Format.Level(characterName: string, startLevel: number, endLevel: number): string
	if endLevel > startLevel then
		return `{characterName}: sube del nivel {startLevel} al {endLevel}`
	end
	return `{characterName}: nivel {startLevel}`
end

function Format.Points(amount: number): string
	return `{amount} {if amount == 1 then "punto" else "puntos"}`
end

RunStats.Format = Format

return RunStats
