-- Tests nuevos (no vienen de Unity): números en texto como los mostraba Unity en español ("0.#" y "0.0" con coma).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local Format = require(ReplicatedStorage.Shared.Util.Format)

describe("Format", function()
	it('Short ("0.#"): hasta un decimal, sin ceros de más, con coma', function()
		expect(Format.Short(8)).toBe("8")
		expect(Format.Short(4.5)).toBe("4,5")
		expect(Format.Short(1.44)).toBe("1,4")
		expect(Format.Short(1.45)).toBe("1,5") -- el medio redondea hacia afuera, como el formato de C#
		expect(Format.Short(2.96)).toBe("3")
		expect(Format.Short(-1.25)).toBe("-1,3")
	end)

	it('Fixed ("0.0"): siempre con la cantidad de decimales pedida', function()
		expect(Format.Fixed(1.4, 1)).toBe("1,4")
		expect(Format.Fixed(2, 1)).toBe("2,0")
		expect(Format.Fixed(0.125, 2)).toBe("0,13")
	end)
end)
