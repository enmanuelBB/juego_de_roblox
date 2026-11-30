-- Nuevo en Roblox (no viene de Unity): el jugador que cae queda en el suelo con un círculo y otro jugador lo revive
-- (decisión del usuario, 2026-11-29). Números del diseño de la fase 3.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local ReviveRules = require(ReplicatedStorage.Shared.Rules.ReviveRules)

describe("ReviveRules", function()
	it("los números del diseño", function()
		expect(ReviveRules.ReviveSeconds).toBe(3)
		expect(ReviveRules.CircleRadius).toBe(2)
		expect(ReviveRules.ReviveHealthFraction).toBe(0.5)
		expect(ReviveRules.BleedOutSeconds).toBe(20)
		expect(ReviveRules.SoloRespawnSeconds).toBe(5)
	end)

	it("revive tras 3 s con un compañero adentro", function()
		local d = ReviveRules.new(0, false)
		d:Advance(1, true)
		d:Advance(1, true)
		expect(d:IsRevived()).toBe(false)
		d:Advance(1, true)
		expect(d:IsRevived()).toBe(true)
		expect(d:Progress()).toBe(1)
	end)

	it("salir del círculo pausa el avance, no lo reinicia", function()
		local d = ReviveRules.new(0, false)
		d:Advance(1, true)
		local before = d:Progress()
		d:Advance(5, false)
		expect(d:Progress()).toBe(before)
		d:Advance(2, true)
		expect(d:IsRevived()).toBe(true)
	end)

	it("sin compañero adentro no avanza", function()
		local d = ReviveRules.new(0, false)
		d:Advance(10, false)
		expect(d:Progress()).toBe(0)
		expect(d:IsRevived()).toBe(false)
	end)

	it("con compañeros, si nadie lo revive se desangra a los 20 s", function()
		local d = ReviveRules.new(0, false)
		expect(d:ShouldRespawn(19.9)).toBe(false)
		expect(d:ShouldRespawn(20)).toBe(true)
	end)

	it("jugando solo reaparece a los 5 s", function()
		local d = ReviveRules.new(0, true)
		expect(d:ShouldRespawn(4.9)).toBe(false)
		expect(d:ShouldRespawn(5)).toBe(true)
	end)

	it("revivido no reaparece", function()
		local d = ReviveRules.new(0, false)
		d:Advance(3, true)
		expect(d:ShouldRespawn(30)).toBe(false)
	end)
end)
