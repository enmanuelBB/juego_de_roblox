--!strict
-- Una votación de "todos tienen que estar de acuerdo" (fase 6, proyecto 2): "Empezar partida" y "Listo" para saltar la
-- pausa entre rondas (decisión del usuario del 2026-12-01). Cada clave (un jugador) vota una vez y puede quitar su
-- voto; quién cuenta lo decide quien pregunta (`eligible`: todos para empezar, los de pie para saltar la pausa).

local VoteTally = {}
VoteTally.__index = VoteTally

export type VoteTally = typeof(setmetatable({} :: { _votes: { [any]: boolean } }, VoteTally))

function VoteTally.new(): VoteTally
	return setmetatable({ _votes = {} }, VoteTally)
end

function VoteTally.Set(self: VoteTally, key: any, on: boolean)
	if on then
		self._votes[key] = true
	else
		self._votes[key] = nil
	end
end

-- Votar si no votó; quitar el voto si ya había votado. Devuelve el voto que queda.
function VoteTally.Toggle(self: VoteTally, key: any): boolean
	local on = not self:Has(key)
	self:Set(key, on)
	return on
end

function VoteTally.Has(self: VoteTally, key: any): boolean
	return self._votes[key] == true
end

function VoteTally.Remove(self: VoteTally, key: any)
	self._votes[key] = nil
end

function VoteTally.Clear(self: VoteTally)
	table.clear(self._votes)
end

-- Votos de los que pueden votar ahora.
function VoteTally.Count(self: VoteTally, eligible: { any }): number
	local count = 0
	for _, key in eligible do
		if self._votes[key] then
			count += 1
		end
	end
	return count
end

-- True si hay al menos uno que puede votar y votaron todos.
function VoteTally.Complete(self: VoteTally, eligible: { any }): boolean
	return #eligible > 0 and self:Count(eligible) == #eligible
end

return VoteTally
