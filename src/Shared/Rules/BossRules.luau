--!strict
-- Reglas de los jefes. Cada habilidad de jefe (BossAbility en los datos del enemigo) solo se usa mientras la vida del
-- jefe esté en su ventana (minHealthFraction < vida <= maxHealthFraction): dos habilidades seguidas (0,5 a 1 y 0 a 0,5)
-- hacen las dos fases.
-- Traducido de Assets/Scripts/Core/Data/BossRules.cs (Unity), que también define AbilityTimers y BossPhaseState.
-- Las habilidades de un jefe se numeran desde 1 (en C#, desde 0).

local BossRules = {}

-- La habilidad está en su ventana de vida: min < vida <= max. Con vida 0 (muerto) nada está activo.
function BossRules.IsActive(ability: any, healthFraction: number): boolean
	return healthFraction > ability.minHealthFraction and healthFraction <= ability.maxHealthFraction
end

-- Para lo que se dispara una sola vez (enfurecer): la vida ya bajó hasta el umbral.
function BossRules.Triggered(ability: any, healthFraction: number): boolean
	return healthFraction <= ability.maxHealthFraction
end

-- Vida con la que se levanta un jefe que resucita (redondeada hacia arriba, mínimo 1).
function BossRules.ReviveHealth(maxHealth: number, ability: any): number
	return math.max(1, math.ceil(maxHealth * ability.reviveHealth))
end

-- La embestida apunta al jugador si está dentro del alcance; si no, al portón.
function BossRules.ChargeTargetsPlayer(distanceToPlayer: number, range: number): boolean
	return distanceToPlayer <= range
end

-- Cuándo le toca a cada habilidad. El tiempo actual se pasa desde fuera para poder probarlo.
local AbilityTimers = {}
AbilityTimers.__index = AbilityTimers

export type AbilityTimers = typeof(setmetatable(
	{} :: {
		_readyAt: { number },
	},
	AbilityTimers
))

function AbilityTimers.new(count: number): AbilityTimers
	return setmetatable({ _readyAt = table.create(math.max(0, count), 0) }, AbilityTimers)
end

function AbilityTimers.Schedule(self: AbilityTimers, index: number, now: number, delay: number)
	if index >= 1 and index <= #self._readyAt then
		self._readyAt[index] = now + delay
	end
end

function AbilityTimers.Due(self: AbilityTimers, index: number, now: number): boolean
	return index >= 1 and index <= #self._readyAt and now >= self._readyAt[index]
end

-- Lo que ya pasó en la pelea con un jefe: habilidades de un solo disparo ya usadas y si ya resucitó.
local BossPhaseState = {}
BossPhaseState.__index = BossPhaseState

export type BossPhaseState = typeof(setmetatable(
	{} :: {
		_fired: { [number]: boolean },
		ReviveUsed: boolean,
	},
	BossPhaseState
))

function BossPhaseState.new(): BossPhaseState
	return setmetatable({ _fired = {}, ReviveUsed = false }, BossPhaseState)
end

-- True la primera vez que se pide para esa habilidad; después false.
function BossPhaseState.TryFireOnce(self: BossPhaseState, abilityIndex: number): boolean
	if self._fired[abilityIndex] then
		return false
	end
	self._fired[abilityIndex] = true
	return true
end

function BossPhaseState.Reset(self: BossPhaseState)
	table.clear(self._fired)
	self.ReviveUsed = false
end

BossRules.AbilityTimers = AbilityTimers
BossRules.BossPhaseState = BossPhaseState

return BossRules
