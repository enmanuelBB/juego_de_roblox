--!strict
-- Nivel de partida estilo League of Legends (fase 6, proyecto 2, decisión del usuario del 2026-12-01). Cada partida
-- empieza en nivel 1 con Q/E/F en rango 0 (bloqueadas) y 1 punto; la XP de la partida sube el nivel y cada nivel da
-- 1 punto para Q, E, F o el sangrado de Alucard. El estado tiene la forma de un personaje de Progression
-- ({ level, xp, abilityRanks, bleedLevel }), así que los puntos, los topes por nivel y las compras son las reglas de
-- Progression traducidas de Unity; solo cambia la curva: la de Unity (100 x nivel^1,5) era para el nivel permanente
-- y dejaría la partida en el nivel 8, sin la segunda definitiva. Números provisionales: se ajustan jugando.

local RunLevel = {}

RunLevel.MaxLevel = 18 -- el de la definitiva 3 (Progression.RankCapForLevel)
RunLevel.TreePointsPerCharacterLevel = 8 -- el nivel permanente da puntos de árbol (usuario, 2026-12-01)

export type RunState = {
	level: number,
	xp: number,
	abilityRanks: { number },
	bleedLevel: number,
}

-- XP para pasar del nivel indicado al siguiente: 100 + 50 x (nivel - 1).
function RunLevel.XpForNextLevel(level: number): number
	return 100 + 50 * (math.max(1, level) - 1)
end

function RunLevel.New(): RunState
	return { level = 1, xp = 0, abilityRanks = { 0, 0, 0 }, bleedLevel = 1 }
end

-- Suma XP y sube los niveles que alcance. Devuelve cuántos subió. En el tope la XP se descarta.
function RunLevel.AddXp(state: RunState, amount: number): number
	if amount <= 0 or state.level >= RunLevel.MaxLevel then
		return 0
	end
	local gained = 0
	state.xp += amount
	while state.level < RunLevel.MaxLevel and state.xp >= RunLevel.XpForNextLevel(state.level) do
		state.xp -= RunLevel.XpForNextLevel(state.level)
		state.level += 1
		gained += 1
	end
	if state.level >= RunLevel.MaxLevel then
		state.xp = 0
	end
	return gained
end

return RunLevel
