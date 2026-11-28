--!strict
-- Nodos de prestigio, globales (valen para todos los personajes). El orden de `nodes` es el orden de compra: el nodo N
-- da el nivel de prestigio N (1 = Doble filo, 2 = Maestría, 3 = Trascendencia).
-- Traducido de Assets/Scripts/Core/Data/PrestigeTreeDefinition.cs (Unity).

local PrestigeTreeDefinition = {}

function PrestigeTreeDefinition.Find(tree: any, nodeId: string?): any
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

return PrestigeTreeDefinition
