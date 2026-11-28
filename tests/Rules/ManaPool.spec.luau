-- Traducido de ManaPoolTests en Assets/Tests/EditMode/CombatTests.cs y de ManaPool_Gain en FrierenTreeTests.cs (Unity).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local ManaPool = require(ReplicatedStorage.Shared.Rules.ManaPool)
local AbilityCooldown = require(ReplicatedStorage.Shared.Rules.AbilityCooldown)

describe("ManaPool", function()
	it("una reserva nueva empieza llena", function()
		local mana = ManaPool.new(100, 4)
		expect(mana:Current()).toBeCloseTo(100, 3)
	end)

	it("TrySpend con suficiente resta y devuelve true", function()
		local mana = ManaPool.new(100, 4)

		expect(mana:TrySpend(25)).toBe(true)
		expect(mana:Current()).toBeCloseTo(75, 3)
	end)

	it("TrySpend sin suficiente no cambia nada", function()
		local mana = ManaPool.new(100, 4)
		mana:TrySpend(90)

		expect(mana:TrySpend(25)).toBe(false)
		expect(mana:Current()).toBeCloseTo(10, 3)
	end)

	it("TrySpend con la cantidad justa funciona", function()
		local mana = ManaPool.new(25, 4)
		expect(mana:TrySpend(25)).toBe(true)
		expect(mana:Current()).toBeCloseTo(0, 3)
	end)

	it("Tick regenera pero nunca pasa del máximo", function()
		local mana = ManaPool.new(100, 4)
		mana:TrySpend(30)

		mana:Tick(2)
		expect(mana:Current()).toBeCloseTo(78, 3)

		mana:Tick(100)
		expect(mana:Current()).toBeCloseTo(100, 3)
	end)

	it("Configure con un máximo menor recorta el actual", function()
		local mana = ManaPool.new(100, 4)
		mana:Configure(60, 8)

		expect(mana:Current()).toBeCloseTo(60, 3)
		expect(mana:RegenPerSecond()).toBeCloseTo(8, 3)
	end)

	it("ráfaga y después ritmo sostenido, como en el diseño", function()
		-- Diseño: unos 5 rayos seguidos (uno cada 3 s) y después uno cada ~6 s.
		local mana = ManaPool.new(100, 4)
		local cooldown = AbilityCooldown.new()
		local now = 0
		local casts = 0

		for _ = 1, 3000 do -- 30 s a 0,01 s
			now += 0.01
			mana:Tick(0.01)
			if cooldown:IsReady(now) and mana:TrySpend(25) then
				cooldown:Start(now, 3)
				casts += 1
			end
		end

		-- 100 maná iniciales + 30 s × 4/s = 220 maná → como máximo 8 rayos en 30 s.
		expect(casts >= 7 and casts <= 8).toBe(true)
	end)

	-- De FrierenTreeTests.cs
	it("Gain suma hasta el máximo", function()
		local pool = ManaPool.new(100, 0)
		pool:TrySpend(50)
		pool:Gain(3)
		expect(pool:Current()).toBeCloseTo(53, 4)
		pool:Gain(500)
		expect(pool:Current()).toBeCloseTo(100, 4)
		pool:Gain(-10)
		expect(pool:Current()).toBeCloseTo(100, 4)
	end)
end)
