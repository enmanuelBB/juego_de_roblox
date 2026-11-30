--!strict
-- Jugador caído y revivir. Nuevo en Roblox, no viene de Unity (en Unity, morir terminaba la partida). Decisión del
-- usuario (2026-11-29): el que cae queda en el suelo con un círculo y otro jugador lo revive estando dentro; el Game
-- Over es solo cuando cae el portón. Los números son la propuesta del diseño de la fase 3.

local ReviveRules = {}
ReviveRules.__index = ReviveRules

ReviveRules.ReviveSeconds = 3 -- segundos dentro del círculo para revivir
ReviveRules.CircleRadius = 2 -- metros
ReviveRules.ReviveHealthFraction = 0.5 -- vida con la que vuelve el revivido
ReviveRules.BleedOutSeconds = 20 -- con compañeros: si nadie lo revive, reaparece en el portón
ReviveRules.SoloRespawnSeconds = 5 -- jugando solo: reaparece en el portón

export type Downed = typeof(setmetatable(
	{} :: {
		_downedAt: number,
		_solo: boolean,
		_progress: number, -- segundos de avance
	},
	ReviveRules
))

function ReviveRules.new(downedAt: number, solo: boolean): Downed
	return setmetatable({ _downedAt = downedAt, _solo = solo, _progress = 0 }, ReviveRules)
end

-- Avanza el revivir solo si hay al menos un compañero dentro del círculo (varios no lo aceleran; salir lo pausa).
function ReviveRules.Advance(self: Downed, dt: number, helperInside: boolean)
	if helperInside and dt > 0 then
		self._progress = math.min(self._progress + dt, ReviveRules.ReviveSeconds)
	end
end

function ReviveRules.Progress(self: Downed): number
	return self._progress / ReviveRules.ReviveSeconds
end

function ReviveRules.IsRevived(self: Downed): boolean
	return self._progress >= ReviveRules.ReviveSeconds
end

-- True cuando debe reaparecer en el portón con la vida llena (nadie lo revivió a tiempo, o juega solo).
function ReviveRules.ShouldRespawn(self: Downed, now: number): boolean
	if self:IsRevived() then
		return false
	end
	local wait = if self._solo then ReviveRules.SoloRespawnSeconds else ReviveRules.BleedOutSeconds
	return now - self._downedAt >= wait
end

return ReviveRules
