--!strict
-- Oro de la partida (fase 6, proyecto 1; D55 y D65: es de la partida y se pierde al terminar). Lo que en Unity era
-- MoneyManager, pero sin guardarse. Cada enemigo que muere da su `moneyReward` completo a todos los jugadores de pie
-- (opción a del usuario: nadie roba muertes y los roles de apoyo cobran igual). Atributo `Oro` del jugador, que solo
-- cambia el servidor. Vuelve a 0 al reiniciar la partida.

local Players = game:GetService("Players")

local Server = script.Parent.Parent
local EnemyService = require(Server.Enemies.EnemyService)
local RoundService = require(Server.Round.RoundService)

local Gold = {}

local gold: { [Player]: number } = {}
local earned: { [Player]: number } = {}
local standing: () -> { Player } = function()
	return {}
end

local function set(player: Player, amount: number)
	gold[player] = amount
	player:SetAttribute("Oro", amount)
end

function Gold.Of(player: Player): number
	return gold[player] or 0
end

-- Oro ganado en esta partida (para el resumen).
function Gold.Earned(player: Player): number
	return earned[player] or 0
end

function Gold.Add(player: Player, amount: number)
	if amount <= 0 then
		return
	end
	set(player, Gold.Of(player) + amount)
	earned[player] = Gold.Earned(player) + amount
end

-- Cobra si alcanza. True si cobró.
function Gold.TrySpend(player: Player, amount: number): boolean
	local current = Gold.Of(player)
	if amount < 0 or current < amount then
		return false
	end
	set(player, current - amount)
	return true
end

-- Devuelve oro cobrado (no cuenta como ganado).
function Gold.Refund(player: Player, amount: number)
	if amount > 0 then
		set(player, Gold.Of(player) + amount)
	end
end

function Gold.ResetAll()
	for _, player in Players:GetPlayers() do
		set(player, 0)
		earned[player] = 0
	end
end

-- Quién cobra las muertes: los jugadores de pie (PlayerCombat se lo pasa, para no requerirlo desde aquí).
function Gold.SetStanding(fn: () -> { Player })
	standing = fn
end

function Gold.Start()
	EnemyService.Died:Connect(function(_id: number, def: any)
		local reward = def.moneyReward or 0
		for _, player in standing() do
			Gold.Add(player, reward)
		end
	end)
	RoundService.Restarted:Connect(Gold.ResetAll)
	Players.PlayerAdded:Connect(function(player)
		set(player, 0)
	end)
	Players.PlayerRemoving:Connect(function(player)
		gold[player] = nil
		earned[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		set(player, Gold.Of(player))
	end
end

return Gold
