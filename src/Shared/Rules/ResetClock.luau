--!strict
-- Cuándo cambian el día y la semana (D63): a las 00:00 UTC, igual para todos. La semana empieza el lunes.
-- Es compartido para que el cliente pueda mostrar "se reinicia en 3 h".

local ResetClock = {}

local DAY = 86400
local WEEK = 7 * DAY
-- El 1 de enero de 1970 (día 0) fue jueves: sumando 3 días, cada semana empieza el lunes.
local MONDAY_OFFSET = 3

-- Número de día desde 1970 (cambia a las 00:00 UTC).
function ResetClock.Day(now: number): number
	return now // DAY
end

-- Número de semana (cambia el lunes a las 00:00 UTC).
function ResetClock.Week(now: number): number
	return (ResetClock.Day(now) + MONDAY_OFFSET) // 7
end

function ResetClock.SecondsUntilNextDay(now: number): number
	return (ResetClock.Day(now) + 1) * DAY - now
end

function ResetClock.SecondsUntilNextWeek(now: number): number
	return (ResetClock.Week(now) + 1) * WEEK - MONDAY_OFFSET * DAY - now
end

return ResetClock
