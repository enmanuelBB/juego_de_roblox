-- Traducido de Assets/Tests/EditMode/MeleeConeTests.cs (Unity).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local MeleeCone = require(ReplicatedStorage.Shared.Rules.MeleeCone)

local FORWARD = Vector3.new(0, 0, 1) -- Vector3.forward de Unity

-- El espadachín en el origen mirando a +Z; alcance 3 m y arco de 120°.
local function hit(point: Vector3, radius: number?): boolean
	return MeleeCone.Contains(Vector3.zero, FORWARD, point, 3, 120, radius)
end

describe("MeleeCone.Contains", function()
	it("adelante y al alcance, golpea", function()
		expect(hit(Vector3.new(0, 0, 2))).toBe(true)
	end)

	it("adelante pero más allá del alcance, no golpea", function()
		expect(hit(Vector3.new(0, 0, 3.5))).toBe(false)
	end)

	it("el radio del cuerpo alarga el alcance", function()
		expect(hit(Vector3.new(0, 0, 3.5), 0.6)).toBe(true)
	end)

	it("dentro del arco, golpea", function()
		expect(hit(Vector3.new(1.7, 0, 1))).toBe(true) -- ~59,5°
	end)

	it("fuera del arco, no golpea", function()
		expect(hit(Vector3.new(1.8, 0, 1))).toBe(false) -- ~61°
	end)

	it("atrás, no golpea", function()
		expect(hit(Vector3.new(0, 0, -1))).toBe(false)
	end)

	it("pegado por atrás, con el radio del cuerpo, golpea", function()
		expect(hit(Vector3.new(0, 0, -0.3), 0.5)).toBe(true)
	end)

	it("la altura se ignora", function()
		expect(hit(Vector3.new(0, 5, 2))).toBe(true)
	end)

	it("mirar inclinado se aplana", function()
		-- Mirar hacia abajo no cambia el cono horizontal.
		expect(MeleeCone.Contains(Vector3.zero, Vector3.new(0, -0.7, 0.7), Vector3.new(0, 0, 2), 3, 120)).toBe(
			true
		)
	end)

	it("sin dirección no golpea nada", function()
		expect(MeleeCone.Contains(Vector3.zero, Vector3.zero, Vector3.new(0, 0, 1), 3, 120)).toBe(false)
	end)
end)
