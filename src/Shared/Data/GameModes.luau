--!strict
-- Modos de juego (decisión D61 de notas/DECISIONES.md del repo de Unity). No vienen de Unity: son propios de Roblox.
-- Los números son de partida y se ajustan jugando.

export type ZoneChoice = "Player" | "Random"

export type GameMode = {
	id: string,
	healthGrowth: number, -- la vida de los enemigos se multiplica por esto en cada ronda
	finalRound: number?, -- ronda en la que termina (nil = no termina: endless)
	overtime: boolean, -- después del jefe principal sigue un tiempo extra (normal y expedición)
	zoneChoice: ZoneChoice, -- quién elige la zona: el jugador o al azar (la misma para todos ese día o semana)
	upgradesEachRound: boolean, -- al terminar cada ronda, cada jugador elige 1 mejora de 3
}

local MODES: { [string]: GameMode } = {
	-- Difícil a propósito para que no dure 40 minutos; jefe principal en la 15 y después tiempo extra.
	Normal = {
		id = "Normal",
		healthGrowth = 1.18,
		finalRound = 15,
		overtime = true,
		zoneChoice = "Player",
		upgradesEachRound = false,
	},
	-- Oleadas infinitas, la dificultad sube con cada horda; puede durar mucho.
	Endless = {
		id = "Endless",
		healthGrowth = 1.10,
		finalRound = nil,
		overtime = false,
		zoneChoice = "Player",
		upgradesEachRound = false,
	},
	-- Recompensas una vez por semana; zona al azar.
	Weekly = {
		id = "Weekly",
		healthGrowth = 1.18,
		finalRound = 15,
		overtime = false,
		zoneChoice = "Random",
		upgradesEachRound = true,
	},
	-- Como el semanal, pero eliges la zona y las recompensas son artefactos y equipo; tiene tiempo extra.
	Expedition = {
		id = "Expedition",
		healthGrowth = 1.18,
		finalRound = 15,
		overtime = true,
		zoneChoice = "Player",
		upgradesEachRound = true,
	},
	-- Unos 5 minutos con condiciones que cambian cada día; se completa al matar al primer jefe (ronda 5).
	Daily = {
		id = "Daily",
		healthGrowth = 1.18,
		finalRound = 5,
		overtime = false,
		zoneChoice = "Random",
		upgradesEachRound = false,
	},
}

local GameModes = {}

-- Rondas de los 3 jefes de cada zona; el de la última es el jefe principal.
GameModes.BossRounds = { 5, 10, 15 }
GameModes.MainBossRound = 15

-- Tiempo extra: la vida de los enemigos crece un 25% cada 15 segundos.
GameModes.OvertimeGrowth = 1.25
GameModes.OvertimeStepSeconds = 15

-- Escalado por jugador extra en el grupo.
GameModes.ExtraPlayerHealth = 0.5 -- +50% de vida de los enemigos
GameModes.ExtraPlayerEnemies = 0.25 -- +25% de enemigos

-- Tope de enemigos por ronda: la dificultad sube por vida, no por cantidad (rendimiento de Roblox con muchos
-- enemigos vivos; se ajusta con el prototipo de horda de la fase 2).
GameModes.MaxEnemiesPerRound = 60

function GameModes.Get(id: string): GameMode?
	return MODES[id]
end

return GameModes
