-- Tests nuevos (no vienen de Unity): comprueban que Mathf imita a Unity donde Luau se comporta distinto.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local Mathf = require(ReplicatedStorage.Shared.Util.Mathf)

describe("Mathf.RoundToInt", function()
	it("redondea al par más cercano en el medio, como Unity (redondeo bancario)", function()
		expect(Mathf.RoundToInt(0.5)).toBe(0)
		expect(Mathf.RoundToInt(1.5)).toBe(2)
		expect(Mathf.RoundToInt(2.5)).toBe(2)
		expect(Mathf.RoundToInt(3.5)).toBe(4)
		expect(Mathf.RoundToInt(-1.5)).toBe(-2)
		expect(Mathf.RoundToInt(-2.5)).toBe(-2)
	end)

	it("fuera del medio redondea normal", function()
		expect(Mathf.RoundToInt(2.4)).toBe(2)
		expect(Mathf.RoundToInt(2.6)).toBe(3)
		expect(Mathf.RoundToInt(-2.6)).toBe(-3)
		expect(Mathf.RoundToInt(7)).toBe(7)
	end)
end)

describe("Mathf.Clamp01", function()
	it("deja el valor entre 0 y 1", function()
		expect(Mathf.Clamp01(-0.5)).toBe(0)
		expect(Mathf.Clamp01(0.25)).toBe(0.25)
		expect(Mathf.Clamp01(3)).toBe(1)
	end)
end)

describe("Mathf.Normalize", function()
	it("un vector casi cero da cero, no NaN (como Vector3.normalized de Unity)", function()
		expect(Mathf.Normalize(Vector3.zero)).toEqual(Vector3.zero)
		expect(Mathf.Normalize(Vector3.new(1e-7, 0, 0))).toEqual(Vector3.zero)
	end)

	it("los demás quedan de largo 1", function()
		expect(Mathf.Normalize(Vector3.new(3, 0, 4)).Magnitude).toBeCloseTo(1, 4)
	end)
end)

describe("Mathf.Angle", function()
	it("da el ángulo en grados entre dos vectores", function()
		expect(Mathf.Angle(Vector3.new(1, 0, 0), Vector3.new(0, 0, 1))).toBeCloseTo(90, 3)
		expect(Mathf.Angle(Vector3.new(1, 0, 0), Vector3.new(1, 0, 0))).toBeCloseTo(0, 3)
		expect(Mathf.Angle(Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0))).toBeCloseTo(180, 3)
	end)

	it("con un vector cero da 0, como Unity", function()
		expect(Mathf.Angle(Vector3.zero, Vector3.new(1, 0, 0))).toBe(0)
	end)
end)
