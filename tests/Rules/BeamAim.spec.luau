-- Traducido de Assets/Tests/EditMode/BeamAimTests.cs (Unity).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local BeamAim = require(ReplicatedStorage.Shared.Rules.BeamAim)

local FORWARD = Vector3.new(0, 0, 1) -- Vector3.forward de Unity

local function expectClose(expected: Vector3, actual: Vector3)
	expect((expected - actual).Magnitude < 1e-4).toBe(true)
end

describe("BeamAim.Direction", function()
	it("va derecho al punto de la mira, con su altura", function()
		-- Bastón a 1,5 m; la mira marca un volador a 4 m de alto y 10 m adelante: el rayo sube hacia él.
		local origin = Vector3.new(0, 1.5, 0)
		local target = Vector3.new(0, 4, 10)

		expectClose((target - origin).Unit, BeamAim.Direction(origin, target, FORWARD))
	end)

	it("apuntando al suelo, baja", function()
		local direction = BeamAim.Direction(Vector3.new(0, 1.5, 0), Vector3.new(0, 0, 5), FORWARD)
		expect(direction.Y < 0).toBe(true)
	end)

	it("con el punto encima del bastón usa la dirección de la mira", function()
		local aim = Vector3.new(0, 0.3, 1)
		expectClose(aim.Unit, BeamAim.Direction(Vector3.one, Vector3.one + Vector3.new(0, 0, 0.05), aim))
	end)

	it("con el punto detrás del bastón usa la dirección de la mira", function()
		-- En tercera persona la mira puede tocar algo entre la cámara y el bastón: no se dispara hacia atrás.
		expectClose(FORWARD, BeamAim.Direction(Vector3.new(0, 1.5, 0), Vector3.new(0, 1.5, -2), FORWARD))
	end)
end)
