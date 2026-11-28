--!strict
-- Boosts de las recompensas por tiempo (D63). `boosts` es la lista guardada en el perfil:
-- { { kind = "xp" | "coins", multiplier, remainingSeconds } }.
-- - Un boost del mismo tipo y multiplicador que uno activo ALARGA su duración, no multiplica.
-- - Tipos distintos conviven (x1,5 de XP y x2 de Monedas a la vez).
-- - Decisión de Claude: si hay dos del mismo tipo con distinto multiplicador, vale el más alto y solo ese corre;
--   el otro espera su turno (así el jugador no pierde el más bajo mientras el alto está activo).
-- - D65: el tiempo corre solo mientras el jugador está en el juego (el servidor llama a Tick solo entonces).

local BoostRules = {}

BoostRules.Kinds = { xp = true, coins = true } :: { [string]: boolean }

-- El boost que corre ahora para ese tipo: el de mayor multiplicador (o nil si no hay).
local function activeIndex(boosts: { any }, kind: string): number?
	local best: number? = nil
	for i, boost in boosts do
		if boost.kind == kind and (best == nil or boost.multiplier > boosts[best].multiplier) then
			best = i
		end
	end
	return best
end

-- Agrega un boost (o alarga el que ya hay con el mismo tipo y multiplicador).
function BoostRules.Add(boosts: { any }, kind: string, multiplier: number, seconds: number)
	if not BoostRules.Kinds[kind] or multiplier <= 1 or seconds <= 0 then
		return
	end
	for _, boost in boosts do
		if boost.kind == kind and boost.multiplier == multiplier then
			boost.remainingSeconds += seconds
			return
		end
	end
	table.insert(boosts, { kind = kind, multiplier = multiplier, remainingSeconds = seconds })
end

-- Multiplicador que se aplica ahora a ese tipo (1 si no hay ninguno).
function BoostRules.Multiplier(boosts: { any }, kind: string): number
	local index = activeIndex(boosts, kind)
	return if index then boosts[index].multiplier else 1
end

-- Segundos que le quedan al boost activo de ese tipo (0 si no hay).
function BoostRules.Remaining(boosts: { any }, kind: string): number
	local index = activeIndex(boosts, kind)
	return if index then boosts[index].remainingSeconds else 0
end

-- Hace correr el tiempo: solo el boost activo de cada tipo gasta. El sobrante pasa al siguiente.
function BoostRules.Tick(boosts: { any }, dt: number)
	for kind in BoostRules.Kinds do
		local left = dt
		while left > 0 do
			local index = activeIndex(boosts, kind)
			if not index then
				break
			end
			local boost = boosts[index]
			local spent = math.min(left, boost.remainingSeconds)
			boost.remainingSeconds -= spent
			left -= spent
			if boost.remainingSeconds <= 0 then
				table.remove(boosts, index)
			end
		end
	end
end

return BoostRules
