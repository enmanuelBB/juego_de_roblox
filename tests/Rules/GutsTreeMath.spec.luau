-- Traducido de Assets/Tests/EditMode/GutsTreeMathTests.cs (Unity). PierceFactor numera a los enemigos desde 1.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local GutsTreeMath = require(ReplicatedStorage.Shared.Rules.GutsTreeMath)

describe("GutsTreeMath", function()
	it("Perforante baja un veinte por ciento por enemigo, hasta el cuarenta", function()
		for _, case in { { 1, 1 }, { 2, 0.8 }, { 3, 0.6 }, { 4, 0.4 }, { 11, 0.4 } } do
			expect(GutsTreeMath.PierceFactor(case[1], 0.2)).toBeCloseTo(case[2], 4)
		end
	end)

	it("sin el nodo, Perforante siempre hace el daño completo", function()
		expect(GutsTreeMath.PierceFactor(6, 0)).toBeCloseTo(1, 4)
	end)

	it("Bestia sin freno crece al bajar la vida", function()
		for _, case in { { 1, 0 }, { 0.55, 0.25 }, { 0.1, 0.5 }, { 0, 0.5 } } do
			expect(GutsTreeMath.LowLifeBonus(case[1], 0.5)).toBeCloseTo(case[2], 4)
		end
	end)

	it("sin el nodo, Bestia sin freno es cero", function()
		expect(GutsTreeMath.LowLifeBonus(0.2, 0)).toBeCloseTo(0, 4)
	end)

	it("Impulso suma cinco por enemigo, tope cincuenta, y se pierde al fallar", function()
		expect(GutsTreeMath.NextMomentum(0, 3, 0.05)).toBeCloseTo(0.15, 4)
		expect(GutsTreeMath.NextMomentum(0.45, 4, 0.05)).toBeCloseTo(0.5, 4)
		expect(GutsTreeMath.NextMomentum(0.3, 0, 0.05)).toBeCloseTo(0, 4)
		expect(GutsTreeMath.MomentumAfterIdle(0.3, 3.5)).toBeCloseTo(0, 4)
		expect(GutsTreeMath.MomentumAfterIdle(0.3, 2)).toBeCloseTo(0.3, 4)
	end)

	it("Remolino cada cuarto golpe", function()
		expect(GutsTreeMath.IsWhirlSwing(4, 4)).toBe(true)
		expect(GutsTreeMath.IsWhirlSwing(8, 4)).toBe(true)
		expect(GutsTreeMath.IsWhirlSwing(3, 4)).toBe(false)
		expect(GutsTreeMath.IsWhirlSwing(0, 4)).toBe(false)
		expect(GutsTreeMath.IsWhirlSwing(4, 0)).toBe(false)
	end)

	it("arco, alcance, intervalo y daño del golpe", function()
		expect(GutsTreeMath.SwingArc(120, 20, false)).toBeCloseTo(140, 4)
		expect(GutsTreeMath.SwingArc(120, 20, true)).toBeCloseTo(360, 4)
		expect(GutsTreeMath.SwingRange(3, 0.5, 1.5, true)).toBeCloseTo(5.25, 4)
		expect(GutsTreeMath.SwingRange(3, 0.5, 1.5, false)).toBeCloseTo(3.5, 4)
		expect(GutsTreeMath.SwingRange(3, 0, 0, true)).toBeCloseTo(3, 4)
		expect(GutsTreeMath.SwingInterval(1.2, true)).toBeCloseTo(1.5, 4)
		expect(GutsTreeMath.SwingInterval(1.2, false)).toBeCloseTo(1.2, 4)
		expect(GutsTreeMath.SwordDamage(30, 0.5, 0.2)).toBe(54)
		expect(GutsTreeMath.SwordDamage(30, 0, 0)).toBe(30)
	end)

	it("Ejecutor solo con enemigos normales aturdidos y bajo el umbral", function()
		expect(GutsTreeMath.ShouldExecute(0.25, true, false, 0.2)).toBe(true)
		expect(GutsTreeMath.ShouldExecute(0.25, true, true, 0.2)).toBe(false) -- los jefes no
		expect(GutsTreeMath.ShouldExecute(0.25, false, false, 0.2)).toBe(false) -- sin aturdir no
		expect(GutsTreeMath.ShouldExecute(0.25, true, false, 0.3)).toBe(false) -- con más vida no
		expect(GutsTreeMath.ShouldExecute(0, true, false, 0.1)).toBe(false) -- sin el nodo no
	end)

	it("Ira contenida sube la Furia a tres", function()
		expect(GutsTreeMath.FuryMultiplier(2, 0)).toBeCloseTo(2, 4)
		expect(GutsTreeMath.FuryMultiplier(2, 3)).toBeCloseTo(3, 4)
	end)

	it("Lucha sin fin bajo el treinta por ciento", function()
		expect(GutsTreeMath.LastStandMultiplier(0.29, 0.25)).toBeCloseTo(0.75, 4)
		expect(GutsTreeMath.LastStandMultiplier(0.3, 0.25)).toBeCloseTo(1, 4)
		expect(GutsTreeMath.LastStandMultiplier(0.1, 0)).toBeCloseTo(1, 4)
	end)

	it("Cazador adelanta un cuarto del enfriamiento", function()
		expect(GutsTreeMath.HunterSeconds(7, 0.25)).toBeCloseTo(1.75, 4)
	end)
end)
