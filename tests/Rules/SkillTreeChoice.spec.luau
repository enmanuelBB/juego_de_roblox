-- Traducido de Assets/Tests/EditMode/SkillTreeChoiceTests.cs (Unity): grupos de "elige 1" y nodos divididos.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect, beforeEach =
	JestGlobals.describe, JestGlobals.it, JestGlobals.expect, JestGlobals.beforeEach

local SkillTreeRules = require(ReplicatedStorage.Shared.Rules.SkillTreeRules)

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

-- core(raíz) - a - { x1 | x2 } (grupo "g")      x1 - t (t depende de x1)
--              a - { h1L | h1R } (grupo "h1") - { h2L | h2R } (grupo "h2"): cada mitad conecta con las dos de abajo
local tree
beforeEach(function()
	tree = {
		nodes = {
			node("core", 1, "", "None", 0, "a"),
			node("a", 1, "", "None", 0, "core"),
			node("x1", 2, "g", "None", 5, "a"),
			node("x2", 3, "g", "None", 7, "a"),
			node("t", 1, "", "None", 0, "x1"),
			node("h1L", 1, "h1", "Left", 0, "a"),
			node("h1R", 1, "h1", "Right", 0, "a"),
			node("h2L", 1, "h2", "Left", 0, "h1L", "h1R"),
			node("h2R", 1, "h2", "Right", 0, "h1L", "h1R"),
		},
	}
	tree.nodes[1].isRoot = true
end)

local function square(id: string): string
	return SkillTreeRules.SquareOf(SkillTreeRules.Find(tree, id))
end

describe("SkillTreeRules: elige 1", function()
	it("con el rival comprado, la opción está tomada", function()
		expect(SkillTreeRules.CanBuy(tree, save(10, "core", "a", "x1"), "x2")).toBe("ChoiceTaken")
	end)

	it("sin rival se puede comprar", function()
		expect(SkillTreeRules.CanBuy(tree, save(10, "core", "a"), "x2")).toBe("None")
	end)

	it("OwnedRival encuentra la otra opción del grupo", function()
		expect(SkillTreeRules.OwnedRival(tree, { "core", "a", "x1" }, "x2")).toBe("x1")
		expect(SkillTreeRules.OwnedRival(tree, { "core", "a" }, "x2")).toBe(nil)
		expect(SkillTreeRules.OwnedRival(tree, { "core", "a" }, "a")).toBe(nil)
	end)

	it("TrySwap devuelve el rival y cobra el nuevo, en el mismo lugar de la lista", function()
		local s = save(1, "core", "a", "x1")
		expect(SkillTreeRules.TrySwap(tree, s, "x2")).toBe(true)
		expect(s.skillPoints).toBe(0) -- 1 + 2 - 3
		expect(s.skillNodes).toEqual({ "core", "a", "x2" })
	end)

	it("si no alcanza ni con el reembolso, faltan puntos", function()
		local s = save(0, "core", "a", "x1")
		expect(SkillTreeRules.CanSwap(tree, s, "x2")).toBe("NoPoints")
		expect(SkillTreeRules.TrySwap(tree, s, "x2")).toBe(false)
		expect(s.skillNodes).toEqual({ "core", "a", "x1" })
		expect(s.skillPoints).toBe(0)
	end)

	it("un cambio que dejaría suelto un nodo comprado no se permite", function()
		expect(SkillTreeRules.CanSwap(tree, save(10, "core", "a", "x1", "t"), "x2")).toBe("WouldDisconnect")
	end)

	it("cambiar una mitad en medio de la cadena conserva las mitades de arriba", function()
		local s = save(0, "core", "a", "h1L", "h2L")
		expect(SkillTreeRules.TrySwap(tree, s, "h1R")).toBe(true)
		expect(s.skillNodes).toEqual({ "core", "a", "h1R", "h2L" })
	end)

	it("sin rival comprado no hay cambio", function()
		expect(SkillTreeRules.CanSwap(tree, save(10, "core", "a"), "x2")).toBe("NoRival")
		expect(SkillTreeRules.CanSwap(tree, save(10, "core", "a", "x2"), "x2")).toBe("NoRival")
		expect(SkillTreeRules.CanSwap(tree, save(10, "core"), "nada")).toBe("UnknownNode")
	end)

	it("cambiar a una opción cuyo vecino no está comprado está bloqueado", function()
		-- h2R cuelga de h1L/h1R: con h2L comprado "a mano" sin h1, cambiar a h2R no está desbloqueado.
		expect(SkillTreeRules.CanSwap(tree, save(10, "core", "a", "h2L"), "h2R")).toBe("Locked")
	end)

	it("de dos opciones del mismo grupo solo cuenta la primera", function()
		expect(SkillTreeRules.Compute(tree, { "core", "a", "x2", "x1" }).MaxHealthBonus).toBe(7)
		expect(SkillTreeRules.Compute(tree, { "core", "a", "x1", "x2" }).MaxHealthBonus).toBe(5)
	end)

	it("Reset devuelve todo, incluso las dos opciones de un guardado roto", function()
		local s = save(0, "core", "a", "x1", "x2")
		expect(SkillTreeRules.Reset(tree, s)).toBe(1 + 1 + 2 + 3)
		expect(s.skillPoints).toBe(7)
		expect(#s.skillNodes).toBe(0)
	end)

	-- Las dos mitades de un nodo dividido son un solo cuadrado en pantalla: comparten la línea que llega y la que sale.
	it("las dos mitades comparten su cuadrado; los demás nodos tienen el suyo", function()
		expect(square("h1L")).toBe(square("h1R"))
		expect(square("h1L")).never.toBe(square("h2L"))
		expect(square("x1")).toBe("x1")
		expect(square("x1")).never.toBe(square("x2"))
	end)

	-- La línea entre dos cuadrados se ilumina si alguna pareja conectada de esos cuadrados está comprada.
	it("la línea se ilumina con cualquiera de las mitades compradas", function()
		local owned = { "core", "a", "h1L", "h2R" }
		local a, h1, h2 = square("a"), square("h1L"), square("h2L")
		expect(SkillTreeRules.LinkLit(tree, owned, a, h1)).toBe(true)
		expect(SkillTreeRules.LinkLit(tree, owned, h1, h2)).toBe(true)
		expect(SkillTreeRules.LinkLit(tree, { "core", "a", "h1R", "h2R" }, h1, h2)).toBe(true)
		expect(SkillTreeRules.LinkLit(tree, { "core", "a", "h1L" }, h1, h2)).toBe(false)
		expect(SkillTreeRules.LinkLit(tree, { "core", "a" }, a, h1)).toBe(false)
	end)

	it("AllConnected detecta una isla", function()
		expect(SkillTreeRules.AllConnected(tree, { "core", "a", "x1", "t" })).toBe(true)
		expect(SkillTreeRules.AllConnected(tree, { "core", "a", "t" })).toBe(false)
		expect(SkillTreeRules.AllConnected(tree, { "core", "fantasma" })).toBe(true) -- ids desconocidos se ignoran
	end)
end)
