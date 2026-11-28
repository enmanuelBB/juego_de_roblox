-- Traducido de los tests SlowRules_* en Assets/Tests/EditMode/FrierenTreeTests.cs (Unity).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local SlowRules = require(ReplicatedStorage.Shared.Rules.SlowRules)

describe("SlowRules", function()
	it("la ralentización más fuerte gana mientras dura", function()
		expect(SlowRules.ShouldReplace(1, false, 0.4)).toBe(true) -- nada activo
		expect(SlowRules.ShouldReplace(0.4, true, 0.4)).toBe(false) -- activo al 60% (x0,4): el 40% del campo no lo pisa
		expect(SlowRules.ShouldReplace(0.6, true, 0.4)).toBe(true) -- la misma (x0,6) lo renueva
		expect(SlowRules.ShouldReplace(0.6, true, 0.6)).toBe(true) -- una más fuerte (x0,4) lo reemplaza
		expect(SlowRules.ShouldReplace(0.6, true, 0.8)).toBe(true) -- una mucho más fuerte también
		expect(SlowRules.ShouldReplace(0.4, false, 0.1)).toBe(true) -- la vieja ya caducó
	end)

	-- La Escarcha (40% por 3 s) no se acorta cuando el campo o el pulso le ponen el mismo 40% por medio segundo.
	it("la misma ralentización se renueva pero nunca se acorta", function()
		expect(SlowRules.EndTime(0.6, true, 13, 0.4, 10, 0.5)).toBeCloseTo(13, 4) -- igual y más corta: se queda la de 13
		expect(SlowRules.EndTime(0.6, true, 13, 0.4, 10, 4)).toBeCloseTo(14, 4) -- igual y más larga: se alarga
		expect(SlowRules.EndTime(0.6, true, 13, 0.6, 10, 0.5)).toBeCloseTo(10.5, 4) -- más fuerte: vale la nueva
		expect(SlowRules.EndTime(0.6, false, 9, 0.4, 10, 0.5)).toBeCloseTo(10.5, 4) -- la vieja ya caducó
	end)
end)
