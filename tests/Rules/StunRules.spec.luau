-- Traducido de Assets/Tests/EditMode/StunTests.cs (Unity).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local StunRules = require(ReplicatedStorage.Shared.Rules.StunRules)
local StunTimer = StunRules.StunTimer

describe("StunRules.Roll", function()
	it("con probabilidad cero nunca aturde", function()
		expect(StunRules.Roll(0, 0)).toBe(false)
	end)

	it("con probabilidad uno siempre aturde", function()
		expect(StunRules.Roll(1, 0.9999)).toBe(true)
	end)

	it("aturde si el dado cae debajo de la probabilidad", function()
		expect(StunRules.Roll(0.3, 0.29)).toBe(true)
	end)

	it("no aturde si el dado cae en la probabilidad o encima", function()
		expect(StunRules.Roll(0.3, 0.3)).toBe(false)
	end)
end)

describe("StunTimer", function()
	it("aturde por los segundos indicados", function()
		local timer = StunTimer.new()
		timer:Apply(10, 1.5)

		expect(timer:IsStunned(10)).toBe(true)
		expect(timer:IsStunned(11.4)).toBe(true)
		expect(timer:IsStunned(11.5)).toBe(false)
	end)

	it("un aturdimiento nuevo más corto no acorta el actual", function()
		local timer = StunTimer.new()
		timer:Apply(10, 2)
		timer:Apply(10.5, 0.5) -- terminaría antes: no acorta

		expect(timer:IsStunned(11.9)).toBe(true)
	end)

	it("un aturdimiento nuevo más largo lo alarga", function()
		local timer = StunTimer.new()
		timer:Apply(10, 1)
		timer:Apply(10.5, 2)

		expect(timer:IsStunned(12.4)).toBe(true)
		expect(timer:IsStunned(12.5)).toBe(false)
	end)

	it("segundos cero o negativos no hacen nada", function()
		local timer = StunTimer.new()
		timer:Apply(10, 0)
		timer:Apply(10, -1)

		expect(timer:IsStunned(10)).toBe(false)
	end)

	it("Clear termina el aturdimiento", function()
		local timer = StunTimer.new()
		timer:Apply(10, 5)
		timer:Clear()

		expect(timer:IsStunned(10.1)).toBe(false)
	end)
end)
