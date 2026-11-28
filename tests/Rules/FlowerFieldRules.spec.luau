-- Traducido de los tests Field_* y Heal_* en Assets/Tests/EditMode/FrierenKitTests.cs (Unity).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local FlowerFieldRules = require(ReplicatedStorage.Shared.Rules.FlowerFieldRules)
local HealOverTime = FlowerFieldRules.HealOverTime

describe("FlowerFieldRules", function()
	it("ClampPoint deja quieto un punto dentro del alcance", function()
		local origin = Vector3.new(1, 0, 1)
		local point = Vector3.new(6, 3, 1)
		expect(FlowerFieldRules.ClampPoint(origin, point, 25)).toEqual(point)
	end)

	it("ClampPoint acerca un punto lejano hasta el alcance, con la misma altura y dirección", function()
		local clamped = FlowerFieldRules.ClampPoint(Vector3.zero, Vector3.new(100, 2, 0), 25)
		expect(clamped.X).toBeCloseTo(25, 3)
		expect(clamped.Z).toBeCloseTo(0, 3)
		expect(clamped.Y).toBeCloseTo(2, 3)
	end)

	it("Contains ignora la altura y cuenta el margen", function()
		local center = Vector3.zero
		expect(FlowerFieldRules.Contains(center, 5, Vector3.new(3, 40, 4))).toBe(true) -- exactamente 5 m en horizontal
		expect(FlowerFieldRules.Contains(center, 5, Vector3.new(6, 0, 0))).toBe(false)
		expect(FlowerFieldRules.Contains(center, 5, Vector3.new(6, 0, 0), 1.5)).toBe(true) -- con el radio del enemigo cuenta
	end)
end)

describe("HealOverTime", function()
	it("acumula lo que sobra, así que los ticks chicos igual suman", function()
		local heal = HealOverTime.new()
		local total = 0
		for _ = 1, 4 do
			total += heal:Add(100, 0.03, 0.25) -- 1 s a 3% de 100 = 3 de vida
		end
		expect(total).toBe(3)
	end)

	it("Reset tira lo que sobraba", function()
		local heal = HealOverTime.new()
		expect(heal:Add(100, 0.03, 0.25)).toBe(0)
		heal:Reset()
		expect(heal:Add(100, 0.03, 0.25)).toBe(0)
	end)
end)
