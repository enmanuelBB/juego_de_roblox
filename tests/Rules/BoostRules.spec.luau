-- Boosts de las recompensas por tiempo (D63, D65).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local BoostRules = require(ReplicatedStorage.Shared.Rules.BoostRules)

describe("BoostRules", function()
	it("sin boosts el multiplicador es uno", function()
		expect(BoostRules.Multiplier({}, "xp")).toBe(1)
		expect(BoostRules.Remaining({}, "xp")).toBe(0)
	end)

	it("el mismo boost dos veces alarga la duración, no multiplica", function()
		local boosts = {}
		BoostRules.Add(boosts, "coins", 2, 900)
		BoostRules.Add(boosts, "coins", 2, 900)
		expect(#boosts).toBe(1)
		expect(BoostRules.Multiplier(boosts, "coins")).toBe(2)
		expect(BoostRules.Remaining(boosts, "coins")).toBe(1800)
	end)

	it("tipos distintos conviven", function()
		local boosts = {}
		BoostRules.Add(boosts, "xp", 1.5, 900)
		BoostRules.Add(boosts, "coins", 2, 900)
		expect(BoostRules.Multiplier(boosts, "xp")).toBe(1.5)
		expect(BoostRules.Multiplier(boosts, "coins")).toBe(2)
	end)

	it("el tiempo gasta el boost y lo quita al terminar", function()
		local boosts = {}
		BoostRules.Add(boosts, "xp", 1.5, 10)
		BoostRules.Tick(boosts, 4)
		expect(BoostRules.Remaining(boosts, "xp")).toBe(6)
		BoostRules.Tick(boosts, 6)
		expect(#boosts).toBe(0)
		expect(BoostRules.Multiplier(boosts, "xp")).toBe(1)
	end)

	it("con dos del mismo tipo vale el más alto y el otro espera su turno", function()
		local boosts = {}
		BoostRules.Add(boosts, "xp", 1.5, 900)
		BoostRules.Add(boosts, "xp", 2, 60)
		expect(BoostRules.Multiplier(boosts, "xp")).toBe(2)
		BoostRules.Tick(boosts, 100) -- 60 s del x2 y los 40 que sobran, del x1,5
		expect(BoostRules.Multiplier(boosts, "xp")).toBe(1.5)
		expect(BoostRules.Remaining(boosts, "xp")).toBe(860)
	end)

	it("ignora tipos desconocidos y valores sin sentido", function()
		local boosts = {}
		BoostRules.Add(boosts, "gems", 2, 900)
		BoostRules.Add(boosts, "xp", 1, 900)
		BoostRules.Add(boosts, "xp", 2, 0)
		expect(#boosts).toBe(0)
	end)
end)
