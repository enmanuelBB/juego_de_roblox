--!strict
-- Reglas de los nodos de prestigio (globales): se compran en orden con monedas y dan el nivel de prestigio.
-- Traducido de Assets/Scripts/Core/Data/PrestigeRules.cs (Unity).
-- `tree` son los datos del prestigio (GameData.Prestige(id)); `data` es el guardado de la cuenta con
-- `prestigeCoins` y `prestigeNodes` (ids comprados). Motivos de bloqueo (texto): "None", "UnknownNode", "Owned",
-- "Locked", "NoCoins".

local PrestigeRules = {}

local function indexOf(tree: any, nodeId: string?): number?
	if tree == nil or tree.nodes == nil or nodeId == nil or nodeId == "" then
		return nil
	end
	for i, node in tree.nodes do
		if node.id == nodeId then
			return i
		end
	end
	return nil
end

-- Nivel de prestigio: cuántos nodos seguidos, desde el primero, están comprados.
function PrestigeRules.Level(tree: any, owned: { string }?): number
	if tree == nil or tree.nodes == nil or owned == nil then
		return 0
	end
	local level = 0
	for _, node in tree.nodes do
		if not table.find(owned, node.id) then
			break
		end
		level += 1
	end
	return level
end

function PrestigeRules.CanBuy(tree: any, data: any, nodeId: string): string
	local index = indexOf(tree, nodeId)
	if index == nil then
		return "UnknownNode"
	end
	if table.find(data.prestigeNodes, nodeId) then
		return "Owned"
	end
	if index > 1 and not table.find(data.prestigeNodes, tree.nodes[index - 1].id) then
		return "Locked"
	end
	if data.prestigeCoins < tree.nodes[index].cost then
		return "NoCoins"
	end
	return "None"
end

function PrestigeRules.TryBuy(tree: any, data: any, nodeId: string): boolean
	if PrestigeRules.CanBuy(tree, data, nodeId) ~= "None" then
		return false
	end
	data.prestigeCoins -= tree.nodes[indexOf(tree, nodeId) :: number].cost
	table.insert(data.prestigeNodes, nodeId)
	return true
end

-- Monedas que cuestan los nodos de prestigio que faltan.
function PrestigeRules.RemainingCost(tree: any, owned: { string }?): number
	if tree == nil or tree.nodes == nil then
		return 0
	end
	local total = 0
	for _, node in tree.nodes do
		if owned == nil or not table.find(owned, node.id) then
			total += node.cost
		end
	end
	return total
end

-- Suma monedas sin pasar de lo que falta comprar (nunca quita las que ya tiene). Devuelve cuántas sumó.
function PrestigeRules.AddCoinsCapped(tree: any, data: any, amount: number): number
	if data == nil or amount <= 0 then
		return 0
	end
	local room = math.max(0, PrestigeRules.RemainingCost(tree, data.prestigeNodes) - data.prestigeCoins)
	local added = math.min(amount, room)
	data.prestigeCoins += added
	return added
end

-- True si las monedas ya alcanzan para todo lo que falta (o no falta nada): se muestra "Monedas máximas".
function PrestigeRules.CoinsAtMax(tree: any, data: any): boolean
	return data ~= nil and data.prestigeCoins >= PrestigeRules.RemainingCost(tree, data.prestigeNodes)
end

return PrestigeRules
