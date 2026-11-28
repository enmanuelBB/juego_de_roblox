-- Traducido de Assets/Tests/EditMode/TimedEffectTests.cs (Unity).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local TimedEffect = require(ReplicatedStorage.Shared.Rules.TimedEffect)

describe("TimedEffect", function()
	it("sin empezar no está activo", function()
		local effect = TimedEffect.new()
		expect(effect:IsActive(0)).toBe(false)
		expect(effect:TryFinish(100)).toBe(false)
	end)

	it("está activo hasta que pasa la duración", function()
		local effect = TimedEffect.new()
		effect:Start(10, 2)

		expect(effect:IsActive(10)).toBe(true)
		expect(effect:IsActive(11.9)).toBe(true)
		expect(effect:IsActive(12)).toBe(false)
	end)

	it("Remaining cuenta hacia atrás y se queda en cero", function()
		local effect = TimedEffect.new()
		effect:Start(0, 8)

		expect(effect:Remaining(0)).toBeCloseTo(8, 3)
		expect(effect:Remaining(5)).toBeCloseTo(3, 3)
		expect(effect:Remaining(9)).toBeCloseTo(0, 3)
	end)

	it("TryFinish devuelve true una sola vez", function()
		local effect = TimedEffect.new()
		effect:Start(0, 2)

		expect(effect:TryFinish(1)).toBe(false) -- aún dura
		expect(effect:TryFinish(2.1)).toBe(true)
		expect(effect:TryFinish(3)).toBe(false) -- ya se avisó
	end)

	it("Cancel lo corta sin avisar que terminó", function()
		local effect = TimedEffect.new()
		effect:Start(0, 5)
		effect:Cancel()

		expect(effect:IsActive(1)).toBe(false)
		expect(effect:TryFinish(10)).toBe(false)
	end)

	it("volver a empezar arranca una corrida nueva", function()
		local effect = TimedEffect.new()
		effect:Start(0, 1)
		effect:TryFinish(2)

		effect:Start(5, 2)
		expect(effect:IsActive(6)).toBe(true)
	end)
end)
