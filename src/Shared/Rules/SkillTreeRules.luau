--!strict
-- Reglas del árbol de habilidades: qué se puede comprar, comprar, cambiar, reiniciar y sumar los bonos.
-- Traducido de Assets/Scripts/Core/Data/SkillTreeRules.cs (Unity), con SkillTreeDefinition.Find.
-- `tree` son los datos del árbol (GameData.SkillTree(id)); `save` es el progreso del personaje con
-- `skillNodes` (ids comprados, en el orden de compra) y `skillPoints`.
-- Los motivos de bloqueo son texto: "None", "UnknownNode", "Owned", "Locked", "NoPoints", "ChoiceTaken" (comprar) y
-- "None", "UnknownNode", "NoRival", "Locked", "NoPoints", "WouldDisconnect" (cambiar una opción).

local TreeBonuses = require(script.Parent.TreeBonuses)
local AlucardTreeMath = require(script.Parent.AlucardTreeMath)

local SkillTreeRules = {}

-- Sin límite de opciones en un grupo (Trascendencia).
SkillTreeRules.NoLimit = math.huge

local function hasGroup(node: any): boolean
	return node.choiceGroup ~= nil and node.choiceGroup ~= ""
end

local function contains(list: { string }?, value: string): boolean
	return list ~= nil and table.find(list, value) ~= nil
end

function SkillTreeRules.Find(tree: any, nodeId: string?): any
	if tree == nil or tree.nodes == nil or nodeId == nil or nodeId == "" then
		return nil
	end
	for _, node in tree.nodes do
		if node.id == nodeId then
			return node
		end
	end
	return nil
end
local find = SkillTreeRules.Find

-- Puntos que da completar una oleada: 1 en las oleadas 1 a 4, 2 en las 5 a 9, 3 en las 10 a 14...
function SkillTreeRules.PointsForWave(wave: number): number
	return 1 + math.max(0, wave) // 5
end

-- La conexión vale en los dos sentidos: basta con que uno de los dos la declare.
local function linked(tree: any, aId: string, b: any): boolean
	if contains(b.connections, aId) then
		return true
	end
	local a = find(tree, aId)
	return a ~= nil and contains(a.connections, b.id)
end

-- Raíz, o con algún vecino (que exista en el árbol) ya comprado.
function SkillTreeRules.IsUnlocked(tree: any, node: any, owned: { string }): boolean
	if node == nil then
		return false
	end
	if node.isRoot then
		return true
	end
	for _, neighbour in node.connections or {} do
		if find(tree, neighbour) ~= nil and table.find(owned, neighbour) then
			return true
		end
	end
	for _, other in tree.nodes or {} do -- la conexión también cuenta si solo la declara el otro nodo
		if table.find(owned, other.id) and contains(other.connections, node.id) then
			return true
		end
	end
	return false
end

local function isSplitGroup(tree: any, group: string): boolean
	for _, node in tree.nodes or {} do
		if node.choiceGroup == group and node.half ~= nil and node.half ~= "None" then
			return true
		end
	end
	return false
end

-- Doble filo: el primer grupo (en el orden de compra) que llegó a 2 opciones; nil si ninguno. Sin nodos partidos.
function SkillTreeRules.DoubledGroup(tree: any, owned: { string }): string?
	local counts: { [string]: number } = {}
	for _, id in owned do
		local node = find(tree, id)
		if node ~= nil and hasGroup(node) and (node.half == nil or node.half == "None") then
			local count = (counts[node.choiceGroup] or 0) + 1
			counts[node.choiceGroup] = count
			if count == 2 then
				return node.choiceGroup
			end
		end
	end
	return nil
end

-- Cuántas opciones de un grupo de "elige 1" se pueden tener. Nivel de prestigio 0: 1. Nivel 1 (Doble filo): 2 en el
-- primer grupo que llegue a 2 (o en cualquiera mientras ninguno llegó), 1 en los demás. Nivel 2 (Maestría): 2.
-- Nivel 3 (Trascendencia): todas. Los grupos de nodos partidos (dos mitades) siempre dejan 1.
function SkillTreeRules.GroupLimit(
	tree: any,
	owned: { string },
	group: string?,
	prestigeLevel: number
): number
	if group == nil or group == "" then
		return SkillTreeRules.NoLimit
	end
	if prestigeLevel <= 0 or isSplitGroup(tree, group) then
		return 1
	end
	if prestigeLevel >= 3 then
		return SkillTreeRules.NoLimit
	end
	if prestigeLevel == 2 then
		return 2
	end
	local doubled = SkillTreeRules.DoubledGroup(tree, owned)
	return if doubled == nil or doubled == group then 2 else 1
end

-- Las opciones compradas del mismo grupo que `nodeId` (sin contarlo), en el orden de compra.
function SkillTreeRules.OwnedRivals(tree: any, owned: { string }, nodeId: string): { string }
	local rivals: { string } = {}
	local node = find(tree, nodeId)
	if node == nil or not hasGroup(node) then
		return rivals
	end
	for _, id in owned do
		if id ~= nodeId then
			local other = find(tree, id)
			if other ~= nil and other.choiceGroup == node.choiceGroup then
				table.insert(rivals, id)
			end
		end
	end
	return rivals
end

-- El primer nodo comprado del mismo grupo que `nodeId` (nil si no tiene grupo o no hay ninguno).
function SkillTreeRules.OwnedRival(tree: any, owned: { string }, nodeId: string): string?
	return SkillTreeRules.OwnedRivals(tree, owned, nodeId)[1]
end

-- prestigeLevel: nivel de prestigio global (0 a 3): cuántas opciones de cada grupo se pueden tener.
function SkillTreeRules.CanBuy(tree: any, save: any, nodeId: string, prestigeLevel: number?): string
	local node = find(tree, nodeId)
	if node == nil then
		return "UnknownNode"
	end
	if table.find(save.skillNodes, nodeId) then
		return "Owned"
	end
	if hasGroup(node) then
		local limit = SkillTreeRules.GroupLimit(tree, save.skillNodes, node.choiceGroup, prestigeLevel or 0)
		if #SkillTreeRules.OwnedRivals(tree, save.skillNodes, nodeId) >= limit then
			return "ChoiceTaken"
		end
	end
	if not SkillTreeRules.IsUnlocked(tree, node, save.skillNodes) then
		return "Locked"
	end
	if save.skillPoints < node.cost then
		return "NoPoints"
	end
	return "None"
end

function SkillTreeRules.TryBuy(tree: any, save: any, nodeId: string, prestigeLevel: number?): boolean
	if SkillTreeRules.CanBuy(tree, save, nodeId, prestigeLevel) ~= "None" then
		return false
	end
	save.skillPoints -= find(tree, nodeId).cost
	table.insert(save.skillNodes, nodeId)
	return true
end

-- Puntos que cuesta todo lo que todavía se puede comprar con este nivel de prestigio: los nodos sueltos que faltan y, de
-- cada grupo, las opciones que quedan hasta su límite (las más caras, para que nunca falten). Con Doble filo y ningún
-- grupo doble todavía, suma una sola segunda opción: la más cara de todos los grupos.
function SkillTreeRules.RemainingCost(tree: any, ownedIds: { string }?, prestigeLevel: number): number
	if tree == nil or tree.nodes == nil then
		return 0
	end
	local owned = ownedIds or {}
	local pickOneDouble = prestigeLevel == 1 and SkillTreeRules.DoubledGroup(tree, owned) == nil
	local total, bestSecond = 0, 0
	local groups: { [string]: { any } } = {}
	local order: { string } = {}
	for _, node in tree.nodes do
		if not hasGroup(node) then
			if not table.find(owned, node.id) then
				total += node.cost
			end
		else
			if groups[node.choiceGroup] == nil then
				groups[node.choiceGroup] = {}
				table.insert(order, node.choiceGroup)
			end
			table.insert(groups[node.choiceGroup], node)
		end
	end
	for _, group in order do
		local members = groups[group]
		local ownedCount = 0
		local missing: { number } = {}
		for _, node in members do
			if table.find(owned, node.id) then
				ownedCount += 1
			else
				table.insert(missing, node.cost)
			end
		end
		table.sort(missing, function(a, b)
			return a > b -- las más caras primero
		end)
		local limit = if pickOneDouble
			then 1
			else math.min(SkillTreeRules.GroupLimit(tree, owned, group, prestigeLevel), #members)
		local slots = math.clamp(limit - ownedCount, 0, #missing)
		for i = 1, slots do
			total += missing[i]
		end
		-- Doble filo sin grupo doble: cualquier grupo (sin nodos partidos) puede tomar una segunda opción.
		if pickOneDouble and not isSplitGroup(tree, group) and ownedCount < 2 and slots < #missing then
			bestSecond = math.max(bestSecond, missing[slots + 1])
		end
	end
	return total + bestSecond
end

-- Suma puntos sin pasar de lo que falta comprar (nunca quita los que ya tiene). Devuelve cuántos sumó de verdad.
function SkillTreeRules.AddPointsCapped(tree: any, save: any, amount: number, prestigeLevel: number): number
	if save == nil or amount <= 0 then
		return 0
	end
	local room =
		math.max(0, SkillTreeRules.RemainingCost(tree, save.skillNodes, prestigeLevel) - save.skillPoints)
	local added = math.min(amount, room)
	save.skillPoints += added
	return added
end

-- True si los puntos ya alcanzan para todo lo que queda (o no queda nada): se muestra "Puntos máximos".
function SkillTreeRules.PointsAtMax(tree: any, save: any, prestigeLevel: number): boolean
	return save ~= nil
		and save.skillPoints >= SkillTreeRules.RemainingCost(tree, save.skillNodes, prestigeLevel)
end

-- True si cada nodo comprado (que exista en el árbol) llega a una raíz pasando solo por nodos comprados.
function SkillTreeRules.AllConnected(tree: any, owned: { string }): boolean
	local reached: { [string]: boolean } = {}
	local queue: { string } = {}
	for _, id in owned do
		local node = find(tree, id)
		if node ~= nil and node.isRoot and not reached[id] then
			reached[id] = true
			table.insert(queue, id)
		end
	end
	local head = 1
	while head <= #queue do
		local current = queue[head]
		head += 1
		for _, id in owned do
			if not reached[id] then
				local node = find(tree, id)
				if node ~= nil and linked(tree, current, node) then
					reached[id] = true
					table.insert(queue, id)
				end
			end
		end
	end
	for _, id in owned do
		if find(tree, id) ~= nil and not reached[id] then
			return false
		end
	end
	return true
end

-- Si se puede cambiar una opción comprada del grupo (`rivalId`, o la primera si es nil) por `nodeId`: el nodo nuevo
-- queda desbloqueado sin contar al rival, alcanzan los puntos con el reembolso, y todo sigue conectado a una raíz.
function SkillTreeRules.CanSwap(tree: any, save: any, nodeId: string, rivalId: string?): string
	local node = find(tree, nodeId)
	if node == nil then
		return "UnknownNode"
	end
	local rivals = SkillTreeRules.OwnedRivals(tree, save.skillNodes, nodeId)
	if #rivals == 0 or table.find(save.skillNodes, nodeId) then
		return "NoRival"
	end
	local rival = rivalId or rivals[1]
	if not table.find(rivals, rival) then
		return "NoRival"
	end
	local after = table.clone(save.skillNodes)
	table.remove(after, table.find(after, rival) :: number)
	if not SkillTreeRules.IsUnlocked(tree, node, after) then
		return "Locked"
	end
	if save.skillPoints + find(tree, rival).cost < node.cost then
		return "NoPoints"
	end
	table.insert(after, nodeId)
	return if SkillTreeRules.AllConnected(tree, after) then "None" else "WouldDisconnect"
end

-- Devuelve el rival (`rivalId`, o el primero) y compra `nodeId` en su mismo lugar de la lista. Todo o nada.
function SkillTreeRules.TrySwap(tree: any, save: any, nodeId: string, rivalId: string?): boolean
	if SkillTreeRules.CanSwap(tree, save, nodeId, rivalId) ~= "None" then
		return false
	end
	local rival = rivalId or SkillTreeRules.OwnedRival(tree, save.skillNodes, nodeId) :: string
	save.skillPoints += find(tree, rival).cost - find(tree, nodeId).cost
	save.skillNodes[table.find(save.skillNodes, rival) :: number] = nodeId
	return true
end

-- El cuadrado de un nodo en pantalla: las dos mitades de un nodo dividido comparten el suyo (su grupo); los demás, su id.
function SkillTreeRules.SquareOf(node: any): string
	if node.half ~= nil and node.half ~= "None" and hasGroup(node) then
		return "#" .. node.choiceGroup
	end
	return node.id
end

-- Si la línea entre dos cuadrados va iluminada: alguna pareja de nodos de esos cuadrados, conectados, está comprada.
function SkillTreeRules.LinkLit(tree: any, owned: { string }, squareA: string, squareB: string): boolean
	for _, a in owned do
		local nodeA = find(tree, a)
		if nodeA ~= nil and SkillTreeRules.SquareOf(nodeA) == squareA then
			for _, b in owned do
				local nodeB = find(tree, b)
				if nodeB ~= nil and SkillTreeRules.SquareOf(nodeB) == squareB and linked(tree, a, nodeB) then
					return true
				end
			end
		end
	end
	return false
end

-- Devuelve los puntos de todo lo comprado y vacía la lista. Un nodo que ya no existe en el árbol se descarta sin
-- reembolso.
function SkillTreeRules.Reset(tree: any, save: any): number
	local refunded = 0
	for _, id in save.skillNodes do
		local node = find(tree, id)
		if node ~= nil then
			refunded += node.cost
		end
	end
	save.skillPoints += refunded
	table.clear(save.skillNodes)
	return refunded
end

-- Suma los efectos de los nodos comprados. Los ids que no existen en el árbol se ignoran. De cada grupo de "elige 1"
-- cuentan como mucho GroupLimit opciones, en el orden de compra (un guardado editado a mano con más no da más).
function SkillTreeRules.Compute(tree: any, ownedIds: { string }?, prestigeLevel: number?): { [string]: any }
	local bonuses = TreeBonuses.new()
	if tree == nil or ownedIds == nil then
		return bonuses
	end
	local taken: { [string]: number } = {}
	for _, id in ownedIds do
		local node = find(tree, id)
		if node ~= nil and node.effects ~= nil then
			local allowed = true
			if hasGroup(node) then
				local count = taken[node.choiceGroup] or 0
				if
					count >= SkillTreeRules.GroupLimit(tree, ownedIds, node.choiceGroup, prestigeLevel or 0)
				then
					allowed = false
				else
					taken[node.choiceGroup] = count + 1
				end
			end
			if allowed then
				for _, effect in node.effects do
					TreeBonuses.Apply(bonuses, effect, AlucardTreeMath.RapidFireDamagePenalty)
				end
			end
		end
	end
	return bonuses
end

return SkillTreeRules
