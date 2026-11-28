-- Traducido de Assets/Tests/EditMode/SoulRulesTests.cs (Unity).
-- Los dos tests que leen Guts.asset, Alucard.asset y Maga.asset pasan al bloque 3 (datos).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local SoulRules = require(ReplicatedStorage.Shared.Rules.SoulRules)

describe("SoulRules", function()
	it("HealAmount es una fracción de la vida máxima, con multiplicador de jefe", function()
		local cases = {
			{ 150, 0.02, false, 3, 3 },
			{ 150, 0.02, true, 3, 9 },
			{ 40, 0.02, false, 3, 1 }, -- mínimo 1
			{ 100, 0.05, false, 3, 5 },
		}
		for _, case in cases do
			expect(SoulRules.HealAmount(case[1], case[2], case[3], case[4])).toBe(case[5])
		end
	end)

	it("HealAmount con fracción cero o negativa no da nada", function()
		for _, fraction in { 0, -0.5 } do
			expect(SoulRules.HealAmount(150, fraction, false, 3)).toBe(0)
			expect(SoulRules.HealAmount(150, fraction, true, 3)).toBe(0)
		end
	end)

	it("IsWithinReach dentro y fuera", function()
		expect(SoulRules.IsWithinReach(Vector3.zero, Vector3.new(1, 0, 0), 1.5)).toBe(true)
		expect(SoulRules.IsWithinReach(Vector3.zero, Vector3.new(2, 0, 0), 1.5)).toBe(false)
	end)

	it("IsWithinReach: el borde exacto cuenta", function()
		expect(SoulRules.IsWithinReach(Vector3.zero, Vector3.new(1.5, 0, 0), 1.5)).toBe(true)
	end)

	it("IsWithinReach ignora la altura", function()
		expect(SoulRules.IsWithinReach(Vector3.new(0, 1, 0), Vector3.new(1, 0.2, 0), 1.5)).toBe(true)
		expect(SoulRules.IsWithinReach(Vector3.zero, Vector3.new(0.5, 40, 0), 1.5)).toBe(true)
	end)
end)
