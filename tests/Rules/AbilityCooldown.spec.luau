-- Traducido de AbilityCooldownTests en Assets/Tests/EditMode/CombatTests.cs (Unity).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local AbilityCooldown = require(ReplicatedStorage.Shared.Rules.AbilityCooldown)

describe("AbilityCooldown", function()
	it("recién creado está listo", function()
		expect(AbilityCooldown.new():IsReady(0)).toBe(true)
	end)

	it("después de Start no está listo hasta que pasa la duración", function()
		local cooldown = AbilityCooldown.new()
		cooldown:Start(10, 3)

		expect(cooldown:IsReady(12.9)).toBe(false)
		expect(cooldown:Remaining(11)).toBeCloseTo(2, 3)
		expect(cooldown:IsReady(13)).toBe(true)
		expect(cooldown:Remaining(20)).toBeCloseTo(0, 3)
	end)

	it("Reset lo deja listo otra vez", function()
		local cooldown = AbilityCooldown.new()
		cooldown:Start(10, 3)
		cooldown:Reset()

		expect(cooldown:IsReady(10)).toBe(true)
	end)
end)
