-- Traducido de Assets/Tests/EditMode/PointCapTests.cs (Unity). Tope de puntos: el saldo nunca pasa de lo que falta
-- comprar (árbol, prestigio y puntos de nivel), y al llegar se muestra "Puntos máximos".
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local Shared = ReplicatedStorage.Shared
local SkillTreeRules = require(Shared.Rules.SkillTreeRules)
local PrestigeRules = require(Shared.Rules.PrestigeRules)
local Progression = require(Shared.Rules.Progression)
local GameData = require(Shared.Data.GameData)
local CharacterDefinition = require(Shared.Data.CharacterDefinition)

local function node(id: string, cost: number, group: string, root: boolean?)
	return {
		id = id,
		displayName = id,
		cost = cost,
		isRoot = root == true,
		choiceGroup = group,
		connections = if root then {} else { "core" },
	}
end

-- Árbol de prueba: core (1) y a (2) sueltos; grupo "g1" con x1, x2, x3 (5 c/u); grupo "g2" con y1 (3) e y2 (4).
local tree = {
	nodes = {
		node("core", 1, "", true),
		node("a", 2, ""),
		node("x1", 5, "g1"),
		node("x2", 5, "g1"),
		node("x3", 5, "g1"),
		node("y1", 3, "g2"),
		node("y2", 4, "g2"),
	},
}
local prestige = { nodes = { { id = "p1", cost = 10 }, { id = "p2", cost = 40 }, { id = "p3", cost = 160 } } }

local function save(points: number, ...: string)
	return { id = "test", skillPoints = points, skillNodes = { ... } }
end

describe("Tope de puntos del árbol", function()
	it("sin prestigio cuenta una opción por grupo, la más cara", function()
		expect(SkillTreeRules.RemainingCost(tree, {}, 0)).toBe(1 + 2 + 5 + 4)
		expect(SkillTreeRules.RemainingCost(tree, { "core", "x1" }, 0)).toBe(2 + 4)
	end)

	it("con Maestría cuenta dos por grupo, y con Trascendencia todas", function()
		expect(SkillTreeRules.RemainingCost(tree, {}, 2)).toBe(3 + 10 + 7)
		expect(SkillTreeRules.RemainingCost(tree, {}, 3)).toBe(3 + 15 + 7)
	end)

	it("con Doble filo suma solo la mejor segunda opción, hasta que un grupo es doble", function()
		-- Ningún grupo doble todavía: una opción por grupo + la segunda más cara de cualquier grupo (5 de g1).
		expect(SkillTreeRules.RemainingCost(tree, {}, 1)).toBe(3 + 5 + 4 + 5)
		-- Con x1 comprada: falta a (2), la de g2 (4) y la mejor segunda (otra de g1, 5).
		expect(SkillTreeRules.RemainingCost(tree, { "core", "x1" }, 1)).toBe(2 + 4 + 5)
		-- g1 ya es el grupo doble: solo falta a y la de g2.
		expect(SkillTreeRules.RemainingCost(tree, { "core", "x1", "x2" }, 1)).toBe(2 + 4)
	end)

	it("con todo comprado es cero", function()
		expect(SkillTreeRules.RemainingCost(tree, { "core", "a", "x1", "x2", "x3", "y1", "y2" }, 3)).toBe(0)
	end)

	it("AddPointsCapped nunca pasa de lo que falta comprar", function()
		local s = save(5, "core", "x1") -- faltan 2 + 4 = 6
		expect(SkillTreeRules.AddPointsCapped(tree, s, 3, 0)).toBe(1)
		expect(s.skillPoints).toBe(6)
		expect(SkillTreeRules.AddPointsCapped(tree, s, 3, 0)).toBe(0)
		expect(s.skillPoints).toBe(6)
		expect(SkillTreeRules.PointsAtMax(tree, s, 0)).toBe(true)
	end)

	it("AddPointsCapped no quita los puntos ya guardados", function()
		local s = save(50, "core", "x1")
		expect(SkillTreeRules.AddPointsCapped(tree, s, 3, 0)).toBe(0)
		expect(s.skillPoints).toBe(50) -- los puntos de antes del tope no se borran
		expect(SkillTreeRules.PointsAtMax(tree, s, 0)).toBe(true)
	end)

	it("PointsAtMax es falso mientras falta algo", function()
		expect(SkillTreeRules.PointsAtMax(tree, save(5, "core", "x1"), 0)).toBe(false)
	end)

	it("el reinicio devuelve todo y queda dentro del tope", function()
		local s = save(6, "core", "x1") -- en el tope (faltan 6)
		SkillTreeRules.Reset(tree, s)
		expect(s.skillPoints).toBe(12)
		expect(SkillTreeRules.RemainingCost(tree, s.skillNodes, 0)).toBe(12)
		expect(SkillTreeRules.PointsAtMax(tree, s, 0)).toBe(true)
	end)
end)

describe("Tope de monedas de prestigio", function()
	it("lo que falta y las monedas con tope", function()
		local data = { prestigeCoins = 0, prestigeNodes = { "p1" } }
		expect(PrestigeRules.RemainingCost(prestige, data.prestigeNodes)).toBe(200)
		data.prestigeCoins = 190
		expect(PrestigeRules.AddCoinsCapped(prestige, data, 50)).toBe(10)
		expect(data.prestigeCoins).toBe(200)
		expect(PrestigeRules.CoinsAtMax(prestige, data)).toBe(true)
	end)

	it("con todo comprado está en el máximo con cero monedas", function()
		local data = { prestigeCoins = 0, prestigeNodes = { "p1", "p2", "p3" } }
		expect(PrestigeRules.RemainingCost(prestige, data.prestigeNodes)).toBe(0)
		expect(PrestigeRules.AddCoinsCapped(prestige, data, 10)).toBe(0)
		expect(PrestigeRules.CoinsAtMax(prestige, data)).toBe(true)
	end)
end)

describe("Tope de puntos de nivel", function()
	local function character(bleeds: boolean)
		return {
			abilities = {
				GameData.New("AbilityDefinition", { kind = "HeavyShot" }),
				GameData.New("AbilityDefinition", { kind = "Mist" }),
				GameData.New("AbilityDefinition", { kind = "Ultimate" }),
			},
			startingWeapons = {
				GameData.New("WeaponDefinition", { baseBleedPerHit = if bleeds then 1 else 0 }),
			},
		}
	end

	it("lo que falta cuenta los rangos, y el sangrado solo si el personaje sangra", function()
		local s = { level = 30, abilityRanks = { 2, 5, 1 }, bleedLevel = 10 }
		expect(Progression.RemainingCost(s, character(false))).toBe(3 + 0 + 2)
		expect(Progression.RemainingCost(s, character(true))).toBe(3 + 0 + 2 + 5)
	end)

	it("los puntos usables nunca pasan de lo que falta, y está al máximo cuando lo cubren", function()
		local guts = character(false)
		local s = { level = 30, abilityRanks = { 5, 5, 1 }, bleedLevel = 1 } -- faltan 2, tiene 19
		expect(Progression.UsablePoints(s, guts)).toBe(2)
		expect(Progression.PointsAtMax(s, guts)).toBe(true)
		local low = { level = 3, abilityRanks = { 1, 1, 0 }, bleedLevel = 1 } -- tiene 1, faltan 11
		expect(Progression.UsablePoints(low, guts)).toBe(1)
		expect(Progression.PointsAtMax(low, guts)).toBe(false)
	end)

	it("AppliesBleed es verdadero solo con un arma que sangra", function()
		expect(CharacterDefinition.AppliesBleed(character(true))).toBe(true)
		expect(CharacterDefinition.AppliesBleed(character(false))).toBe(false)
	end)
end)
