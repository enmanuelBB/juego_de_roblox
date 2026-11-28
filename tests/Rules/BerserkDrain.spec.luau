-- Traducido de Assets/Tests/EditMode/BerserkDrainTests.cs (Unity).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local BerserkDrain = require(ReplicatedStorage.Shared.Rules.BerserkDrain)

local function sum(drain, total: number, step: number, max: number, fraction: number): number
	local lost = 0
	local t = 0
	while t < total - 1e-4 do
		lost += drain:Advance(step, max, fraction)
		t += step
	end
	return lost
end

describe("BerserkDrain", function()
	it("el 2% de 150 son tres por segundo", function()
		expect(sum(BerserkDrain.new(), 1, 0.1, 150, 0.02)).toBe(3)
		expect(sum(BerserkDrain.new(), 2, 0.1, 150, 0.02)).toBe(6)
	end)

	it("pasos chicos nunca pierden ni duplican puntos", function()
		-- 100 de vida y 1%: 1 punto por segundo, en pasos de 0,016 s (como a ~60 fps)
		local lost = sum(BerserkDrain.new(), 10, 0.016, 100, 0.01)
		expect(math.abs(lost - 10) <= 1).toBe(true)
	end)

	it("un paso grande da los puntos enteros", function()
		local drain = BerserkDrain.new()
		expect(drain:Advance(1.5, 200, 0.02)).toBe(6) -- 200 x 0,02 x 1,5 = 6
	end)

	it("con datos inválidos no se pierde nada", function()
		local drain = BerserkDrain.new()
		expect(drain:Advance(0, 150, 0.02)).toBe(0)
		expect(drain:Advance(-1, 150, 0.02)).toBe(0)
		expect(drain:Advance(1, 0, 0.02)).toBe(0)
		expect(drain:Advance(1, 150, 0)).toBe(0)
	end)

	it("Reset olvida lo que sobraba", function()
		local drain = BerserkDrain.new()
		drain:Advance(0.2, 150, 0.02) -- 0,6 de punto guardado
		drain:Reset()

		expect(drain:Advance(0.2, 150, 0.02)).toBe(0)
	end)

	it("Allowed nunca deja menos de uno", function()
		local cases = { { 5, 9, 4 }, { 150, 3, 3 }, { 1, 5, 0 }, { 0, 5, 0 }, { 10, -2, 0 } }
		for _, case in cases do
			expect(BerserkDrain.Allowed(case[1], case[2])).toBe(case[3])
		end
	end)

	it("ShouldStop con uno o menos", function()
		expect(BerserkDrain.ShouldStop(2)).toBe(false)
		expect(BerserkDrain.ShouldStop(1)).toBe(true)
		expect(BerserkDrain.ShouldStop(0)).toBe(true)
	end)
end)
