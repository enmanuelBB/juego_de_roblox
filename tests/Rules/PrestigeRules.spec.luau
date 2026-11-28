-- Traducido de Assets/Tests/EditMode/PrestigeRulesTests.cs (Unity): los nodos de prestigio globales y el límite de
-- opciones por grupo de "elige 1" que dan.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect, beforeEach =
	JestGlobals.describe, JestGlobals.it, JestGlobals.expect, JestGlobals.beforeEach

local Rules = ReplicatedStorage.Shared.Rules
local SkillTreeRules = require(Rules.SkillTreeRules)
local PrestigeRules = require(Rules.PrestigeRules)

local function node(id: string, cost: number, group: string, half: string, health: number, ...: string)
	return {
		id = id,
		displayName = id,
		cost = cost,
		choiceGroup = group,
		half = half,
		isRoot = false,
		connections = { ... },
		effects = if health > 0 then { { type = "MaxHealth", value = health } } else {},
	}
end

local function save(points: number, ...: string)
	return { id = "test", skillPoints = points, skillNodes = { ... } }
end

-- core(raíz) - a - { x1 | x2 | x3 } (grupo "g")
--              a - { y1 | y2 }      (grupo "k")
--              a - { hL | hR }      (grupo "h", nodo partido)
local tree, prestige
beforeEach(function()
	tree = {
		nodes = {
			node("core", 1, "", "None", 0, "a"),
			node("a", 1, "", "None", 0, "core"),
			node("x1", 2, "g", "None", 5, "a"),
			node("x2", 3, "g", "None", 7, "a"),
			node("x3", 4, "g", "None", 11, "a"),
			node("y1", 1, "k", "None", 13, "a"),
			node("y2", 1, "k", "None", 17, "a"),
			node("hL", 1, "h", "Left", 19, "a"),
			node("hR", 1, "h", "Right", 23, "a"),
		},
	}
	tree.nodes[1].isRoot = true
	prestige = {
		nodes = {
			{ id = "p1", displayName = "Doble filo", cost = 10 },
			{ id = "p2", displayName = "Maestría", cost = 40 },
			{ id = "p3", displayName = "Trascendencia", cost = 160 },
		},
	}
end)

describe("SkillTreeRules con prestigio", function()
	it("el límite del grupo depende del nivel de prestigio", function()
		for _, case in { { 0, 1 }, { 2, 2 }, { 3, SkillTreeRules.NoLimit } } do
			expect(SkillTreeRules.GroupLimit(tree, { "core", "a", "x1" }, "g", case[1])).toBe(case[2])
		end
	end)

	it("sin nivel se comporta como nivel cero", function()
		expect(SkillTreeRules.CanBuy(tree, save(10, "core", "a", "x1"), "x2")).toBe("ChoiceTaken")
	end)

	it("Doble filo permite una segunda opción solo en el primer grupo que la toma", function()
		local s = save(20, "core", "a", "x1", "y1")
		expect(SkillTreeRules.CanBuy(tree, s, "x2", 1)).toBe("None")
		expect(SkillTreeRules.TryBuy(tree, s, "x2", 1)).toBe(true)
		expect(SkillTreeRules.CanBuy(tree, s, "y2", 1)).toBe("ChoiceTaken") -- el otro grupo sigue en 1
		expect(SkillTreeRules.CanBuy(tree, s, "x3", 1)).toBe("ChoiceTaken") -- el grupo especial llega a 2, no a 3
	end)

	it("el grupo doble es el primero que llega a dos, en el orden de compra", function()
		expect(SkillTreeRules.DoubledGroup(tree, { "core", "a", "y1", "x1", "y2", "x2" })).toBe("k")
		expect(SkillTreeRules.DoubledGroup(tree, { "core", "a", "x1", "y1" })).toBe(nil)
	end)

	it("el grupo doble ignora los nodos partidos", function()
		expect(SkillTreeRules.DoubledGroup(tree, { "core", "a", "hL", "hR" })).toBe(nil)
	end)

	it("Maestría permite dos en todos los grupos, pero no tres", function()
		local s = save(20, "core", "a", "x1", "x2", "y1")
		expect(SkillTreeRules.CanBuy(tree, s, "y2", 2)).toBe("None")
		expect(SkillTreeRules.CanBuy(tree, s, "x3", 2)).toBe("ChoiceTaken")
	end)

	it("Trascendencia permite todas las opciones", function()
		expect(SkillTreeRules.CanBuy(tree, save(20, "core", "a", "x1", "x2"), "x3", 3)).toBe("None")
	end)

	it("los nodos partidos dejan una sola mitad, incluso con Trascendencia", function()
		expect(SkillTreeRules.CanBuy(tree, save(20, "core", "a", "hL"), "hR", 3)).toBe("ChoiceTaken")
	end)

	it("Compute cuenta las opciones hasta el límite", function()
		local owned = { "core", "a", "x1", "x2" }
		expect(SkillTreeRules.Compute(tree, owned, 0).MaxHealthBonus).toBe(5) -- nivel 0: solo la primera
		expect(SkillTreeRules.Compute(tree, owned, 2).MaxHealthBonus).toBe(12) -- nivel 2: las dos
		expect(SkillTreeRules.Compute(tree, owned).MaxHealthBonus).toBe(5) -- sin nivel = nivel 0
	end)

	it("con Doble filo cuentan dos solo en el grupo especial", function()
		-- Guardado editado a mano con dos grupos dobles: solo cuenta el primero que llegó a 2 (g).
		local owned = { "core", "a", "x1", "x2", "y1", "y2" }
		expect(SkillTreeRules.Compute(tree, owned, 1).MaxHealthBonus).toBe(5 + 7 + 13)
	end)

	it("OwnedRivals lista todas las opciones tomadas del grupo, en orden", function()
		expect(SkillTreeRules.OwnedRivals(tree, { "core", "a", "x1", "y1", "x2" }, "x3")).toEqual({
			"x1",
			"x2",
		})
		expect(#SkillTreeRules.OwnedRivals(tree, { "core", "a" }, "x3")).toBe(0)
	end)

	it("TrySwap reemplaza al rival elegido, en su lugar", function()
		local s = save(10, "core", "a", "x1", "x2")
		expect(SkillTreeRules.TrySwap(tree, s, "x3", "x1")).toBe(true)
		expect(s.skillNodes).toEqual({ "core", "a", "x3", "x2" })
		expect(s.skillPoints).toBe(10 + 2 - 4)
	end)

	it("un cambio dentro del grupo doble lo mantiene doble", function()
		local s = save(10, "core", "a", "x1", "x2", "y1")
		expect(SkillTreeRules.TrySwap(tree, s, "x3", "x2")).toBe(true)
		expect(SkillTreeRules.DoubledGroup(tree, s.skillNodes)).toBe("g")
	end)

	it("un rival de otro grupo no sirve para cambiar", function()
		expect(SkillTreeRules.CanSwap(tree, save(10, "core", "a", "x1", "y1"), "x2", "y1")).toBe("NoRival")
	end)
end)

describe("PrestigeRules", function()
	it("el nivel cuenta los nodos en orden", function()
		expect(PrestigeRules.Level(prestige, {})).toBe(0)
		expect(PrestigeRules.Level(prestige, { "p2" })).toBe(0)
		expect(PrestigeRules.Level(prestige, { "p2", "p1" })).toBe(2)
		expect(PrestigeRules.Level(prestige, { "p1", "p2", "p3" })).toBe(3)
		expect(PrestigeRules.Level(nil, { "p1" })).toBe(0)
	end)

	it("para comprar hace falta el nodo anterior y monedas suficientes", function()
		local data = { prestigeCoins = 500, prestigeNodes = {} }
		expect(PrestigeRules.CanBuy(prestige, data, "p1")).toBe("None")
		expect(PrestigeRules.CanBuy(prestige, data, "p2")).toBe("Locked")
		expect(PrestigeRules.CanBuy(prestige, data, "nope")).toBe("UnknownNode")
		data.prestigeCoins = 9
		expect(PrestigeRules.CanBuy(prestige, data, "p1")).toBe("NoCoins")
	end)

	it("TryBuy gasta las monedas y anota el nodo", function()
		local data = { prestigeCoins = 50, prestigeNodes = {} }
		expect(PrestigeRules.TryBuy(prestige, data, "p1")).toBe(true)
		expect(data.prestigeCoins).toBe(40)
		expect(table.find(data.prestigeNodes, "p1")).never.toBe(nil)
		expect(PrestigeRules.CanBuy(prestige, data, "p1")).toBe("Owned")
		expect(PrestigeRules.TryBuy(prestige, data, "p2")).toBe(true)
		expect(data.prestigeCoins).toBe(0)
		expect(PrestigeRules.TryBuy(prestige, data, "p3")).toBe(false)
	end)
end)
