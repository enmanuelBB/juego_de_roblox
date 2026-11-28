-- Tests nuevos (no vienen de Unity): la escala metros ↔ studs (decisión D64).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local Units = require(ReplicatedStorage.Shared.Util.Units)

describe("Units", function()
	it("un metro son 3,5 studs", function()
		expect(Units.ToStuds(1)).toBeCloseTo(3.5, 6)
		expect(Units.ToStuds(60)).toBeCloseTo(210, 6) -- distancia de la aparición al portón
	end)

	it("ida y vuelta da lo mismo", function()
		expect(Units.ToMeters(Units.ToStuds(12.5))).toBeCloseTo(12.5, 6)
	end)

	it("el vampiro, a 5 m/s, va cerca de la velocidad normal de Roblox (16 studs/s)", function()
		expect(math.abs(Units.ToStuds(5) - 16) < 2).toBe(true)
	end)
end)
