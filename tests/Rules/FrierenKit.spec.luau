-- Cuentas del kit de Frieren: carga del Zoltraak medida por el servidor (ZoltraakCaster.cs) y aceleración del pulso
-- (PlayerAbilities.cs Update con ManaPulseEffect.cs) de Unity, sin los bonos del árbol (fase 5, kit base).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local Shared = ReplicatedStorage.Shared
local FrierenKit = require(Shared.Rules.FrierenKit)
local GameData = require(Shared.Data.GameData)
local StaffDefinition = require(Shared.Data.StaffDefinition)

local staff = GameData.Weapon("Baston")

describe("FrierenKit", function()
	it("la carga es la fracción del tiempo mantenido", function()
		expect(FrierenKit.ChargeFraction(1.2, 0.6)).toBeCloseTo(0.5, 5)
		expect(FrierenKit.ChargeFraction(1.2, 0)).toBe(0)
	end)

	it("mantener más de la cuenta no pasa de la carga completa", function()
		expect(FrierenKit.ChargeFraction(1.2, 5)).toBe(1)
	end)

	it("un tiempo negativo (relojes desfasados) cuenta como sin carga", function()
		expect(FrierenKit.ChargeFraction(1.2, -1)).toBe(0)
	end)

	it("el Zoltraak va del 40% al daño completo y crece de radio con la carga", function()
		local empty = FrierenKit.Zoltraak(staff, 0)
		local full = FrierenKit.Zoltraak(staff, 1)
		expect(full.Damage).toBe(StaffDefinition.ZoltraakDamageAt(staff, 0, 1))
		expect(full.Damage).toBe(45)
		expect(empty.Damage).toBe(18)
		expect(empty.Radius).toBeCloseTo(2.5, 5)
		expect(full.Radius).toBeCloseTo(4, 5)
	end)

	it("el Poder de la estación multiplica el daño del Zoltraak pero no su radio", function()
		local powered = FrierenKit.Zoltraak(staff, 1, 2)
		expect(powered.Damage).toBe(StaffDefinition.ZoltraakDamageAt(staff, 2, 1))
		expect(powered.Damage).toBe(72) -- 45 x 1,6
		expect(powered.Radius).toBeCloseTo(4, 5)
	end)

	it("el pulso adelanta la recarga de las otras habilidades lo mismo que el tiempo que pasa", function()
		expect(FrierenKit.PulseSpeedUp(0.5, 2)).toBeCloseTo(0.5, 5)
		expect(FrierenKit.PulseSpeedUp(0.5, 1)).toBe(0)
		expect(FrierenKit.PulseTickSeconds).toBe(0.25)
	end)
end)
