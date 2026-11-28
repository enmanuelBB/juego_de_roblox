-- Traducido de Assets/Tests/EditMode/FuryMeterTests.cs (Unity).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local FuryMeter = require(ReplicatedStorage.Shared.Rules.FuryMeter)

describe("FuryMeter", function()
	it("empieza vacía", function()
		local meter = FuryMeter.new(100)

		expect(meter:Current()).toBeCloseTo(0, 4)
		expect(meter:Fraction()).toBeCloseTo(0, 4)
		expect(meter:IsFull()).toBe(false)
	end)

	it("Add sube la barra", function()
		local meter = FuryMeter.new(100)
		meter:Add(30)

		expect(meter:Current()).toBeCloseTo(30, 4)
		expect(meter:Fraction()).toBeCloseTo(0.3, 4)
	end)

	it("Add nunca pasa del máximo", function()
		local meter = FuryMeter.new(100)
		meter:Add(80)
		meter:Add(80)

		expect(meter:Current()).toBeCloseTo(100, 4)
		expect(meter:IsFull()).toBe(true)
	end)

	it("Add ignora cantidades cero o negativas", function()
		for _, amount in { 0, -5 } do
			local meter = FuryMeter.new(100)
			meter:Add(40)
			meter:Add(amount)

			expect(meter:Current()).toBeCloseTo(40, 4)
		end
	end)

	it("TryConsume con la barra llena la vacía", function()
		local meter = FuryMeter.new(100)
		meter:Add(100)

		expect(meter:TryConsume()).toBe(true)
		expect(meter:Current()).toBeCloseTo(0, 4)
		expect(meter:IsFull()).toBe(false)
	end)

	it("TryConsume sin la barra llena no hace nada", function()
		local meter = FuryMeter.new(100)
		meter:Add(99)

		expect(meter:TryConsume()).toBe(false)
		expect(meter:Current()).toBeCloseTo(99, 4)
	end)

	-- Eco de furia: al gastar la barra llena queda en el relleno.
	it("TryConsume con relleno deja la barra en el relleno", function()
		local meter = FuryMeter.new(100)
		meter:Add(100)

		expect(meter:TryConsume(30)).toBe(true)
		expect(meter:Current()).toBeCloseTo(30, 4)
	end)

	it("TryConsume con relleno sin la barra llena no hace nada", function()
		local meter = FuryMeter.new(100)
		meter:Add(50)

		expect(meter:TryConsume(30)).toBe(false)
		expect(meter:Current()).toBeCloseTo(50, 4)
	end)

	it("Reset vacía la barra", function()
		local meter = FuryMeter.new(100)
		meter:Add(60)
		meter:Reset()

		expect(meter:Current()).toBeCloseTo(0, 4)
	end)

	it("con máximo cero nunca se llena y no tiene fracción", function()
		local meter = FuryMeter.new(0)
		meter:Add(10)

		expect(meter:IsFull()).toBe(false)
		expect(meter:TryConsume()).toBe(false)
		expect(meter:Fraction()).toBeCloseTo(0, 4)
		expect(meter:Current()).toBeCloseTo(0, 4)
	end)

	it("GainForHits da cinco por enemigo, con tope de veinte por golpe", function()
		local cases = { { 0, 0 }, { -3, 0 }, { 1, 5 }, { 3, 15 }, { 4, 20 }, { 10, 20 } }
		for _, case in cases do
			expect(FuryMeter.GainForHits(case[1], 5, 20)).toBeCloseTo(case[2], 4)
		end
	end)
end)
