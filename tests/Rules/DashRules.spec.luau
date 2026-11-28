-- Traducido de Assets/Tests/EditMode/DashRulesTests.cs (Unity).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local DashRules = require(ReplicatedStorage.Shared.Rules.DashRules)

describe("DashRules.Direction", function()
	it("con entrada de movimiento usa la entrada", function()
		local d = DashRules.Direction(Vector3.new(1, 0, 0), Vector3.new(0, 0, 1))
		expect(d.X).toBeCloseTo(1, 4)
		expect(d.Z).toBeCloseTo(0, 4)
	end)

	it("sin entrada usa hacia donde mira", function()
		local d = DashRules.Direction(Vector3.zero, Vector3.new(0, 0, 3))
		expect(d.X).toBeCloseTo(0, 4)
		expect(d.Z).toBeCloseTo(1, 4)
	end)

	it("una entrada muy chica cuenta como sin entrada", function()
		local d = DashRules.Direction(Vector3.new(0.05, 0, 0), Vector3.new(0, 0, 1))
		expect(d.Z).toBeCloseTo(1, 4)
	end)

	it("sin entrada ni mira da cero", function()
		expect(DashRules.Direction(Vector3.zero, Vector3.zero)).toEqual(Vector3.zero)
	end)

	it("el resultado es plano y de largo 1", function()
		local d = DashRules.Direction(Vector3.zero, Vector3.new(0, -0.7, 0.7))
		expect(d.Y).toBeCloseTo(0, 4)
		expect(d.Magnitude).toBeCloseTo(1, 4)
	end)

	it("la entrada también se normaliza", function()
		local d = DashRules.Direction(Vector3.new(3, 0, 4), Vector3.new(0, 0, 1))
		expect(d.Magnitude).toBeCloseTo(1, 4)
	end)
end)
