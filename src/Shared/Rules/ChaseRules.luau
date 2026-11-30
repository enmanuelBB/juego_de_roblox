--!strict
-- A quién persigue un enemigo: a un jugador o al portón.
-- Traducido de ChooseTarget de Assets/Scripts/Gameplay/Enemies/EnemyAI.cs (Unity), para varios jugadores: entre los
-- que están dentro de `detectionRange` y delante (no detrás respecto al portón: anti-kiting), el más cercano. Si lo
-- persigue `chaseGiveUpTime` segundos seguidos se cansa y lo ignora `giveUpCooldown` segundos.
-- Solo cuenta el plano horizontal. Las distancias, en las unidades que use el que llama.

local Mathf = require(script.Parent.Parent.Util.Mathf)

local ChaseRules = {}
ChaseRules.__index = ChaseRules

export type Def = {
	detectionRange: number,
	directionTolerance: number,
	chaseGiveUpTime: number,
	giveUpCooldown: number,
}

export type Chase = typeof(setmetatable(
	{} :: {
		_timer: number,
		_ignoreUntil: number,
	},
	ChaseRules
))

function ChaseRules.new(): Chase
	return setmetatable({ _timer = 0, _ignoreUntil = -math.huge }, ChaseRules)
end

-- Índice (desde 1) del jugador que persigue, o nil si va al portón.
function ChaseRules.Choose(
	self: Chase,
	dt: number,
	now: number,
	position: Vector3,
	gate: Vector3,
	players: { Vector3 },
	def: Def
): number?
	if now < self._ignoreUntil then
		self._timer = 0
		return nil
	end

	local toGate = Mathf.Normalize(Mathf.Flat(gate - position))
	local best: number? = nil
	local bestDistance = def.detectionRange
	for index, player in players do
		local offset = Mathf.Flat(player - position)
		local distance = offset.Magnitude
		local inFront = toGate:Dot(Mathf.Normalize(offset)) >= def.directionTolerance
		if distance <= bestDistance and inFront then
			best = index
			bestDistance = distance
		end
	end

	if best == nil then
		self._timer = 0
		return nil
	end

	self._timer += dt
	if self._timer >= def.chaseGiveUpTime - Mathf.TimeEpsilon then
		self._ignoreUntil = now + def.giveUpCooldown
		self._timer = 0
		return nil
	end
	return best
end

return ChaseRules
