-- Traducido de los tests Hover_* en Assets/Tests/EditMode/FrierenKitTests.cs (Unity).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local HoverMath = require(ReplicatedStorage.Shared.Rules.HoverMath)

describe("HoverMath.Offset", function()
	it("sin altura da cero aunque haya balanceo", function()
		expect(HoverMath.Offset(1.3, 0, 0.05, 2.5)).toBeCloseTo(0, 6)
	end)

	it("oscila alrededor de la altura", function()
		expect(HoverMath.Offset(0, 0.45, 0.05, 2.5)).toBeCloseTo(0.45, 4)
		expect(HoverMath.Offset(0.625, 0.45, 0.05, 2.5)).toBeCloseTo(0.5, 4) -- a un cuarto del periodo: cresta
		expect(HoverMath.Offset(1.875, 0.45, 0.05, 2.5)).toBeCloseTo(0.4, 4) -- a tres cuartos: valle
	end)
end)
