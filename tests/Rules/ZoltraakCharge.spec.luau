-- Traducido de los tests Charge_* en Assets/Tests/EditMode/FrierenKitTests.cs (Unity).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local ZoltraakCharge = require(ReplicatedStorage.Shared.Rules.ZoltraakCharge)

describe("ZoltraakCharge", function()
	it("empieza vacía y se llena en el tiempo de carga", function()
		local charge = ZoltraakCharge.new()
		charge:Begin(1.2)
		expect(charge:IsCharging()).toBe(true)
		expect(charge:Fraction()).toBeCloseTo(0, 4)

		charge:Tick(0.6)
		expect(charge:Fraction()).toBeCloseTo(0.5, 4)

		charge:Tick(5)
		expect(charge:Fraction()).toBeCloseTo(1, 4) -- no pasa de 1
	end)

	it("Release devuelve la fracción y se reinicia", function()
		local charge = ZoltraakCharge.new()
		charge:Begin(1)
		charge:Tick(0.25)

		expect(charge:Release()).toBeCloseTo(0.25, 4)
		expect(charge:IsCharging()).toBe(false)
		expect(charge:Release()).toBeCloseTo(0, 4) -- soltar sin cargar no da nada
	end)

	it("Cancel para sin disparar", function()
		local charge = ZoltraakCharge.new()
		charge:Begin(1)
		charge:Tick(0.5)
		charge:Cancel()
		expect(charge:IsCharging()).toBe(false)
		expect(charge:Fraction()).toBeCloseTo(0, 4)
	end)

	it("Tick sin estar cargando no hace nada", function()
		local charge = ZoltraakCharge.new()
		charge:Tick(3)
		expect(charge:Fraction()).toBeCloseTo(0, 4)
	end)
end)
