-- Traducido de Assets/Scripts/Gameplay/Enemies/EnemyProjectile.cs (Unity), que no tenía tests propios.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local ProjectileMath = require(ReplicatedStorage.Shared.Rules.ProjectileMath)

local function expectVector(actual: Vector3, expected: Vector3)
	expect(actual.X).toBeCloseTo(expected.X, 4)
	expect(actual.Y).toBeCloseTo(expected.Y, 4)
	expect(actual.Z).toBeCloseTo(expected.Z, 4)
end

describe("ProjectileMath", function()
	it("vive 6 s y toca con medio tamaño más 0,1", function()
		expect(ProjectileMath.Lifetime).toBe(6)
		expect(ProjectileMath.HitRadius(0.4)).toBeCloseTo(0.3, 5)
	end)

	it("sin movimiento del objetivo va derecho a él", function()
		expectVector(
			ProjectileMath.Launch(Vector3.zero, Vector3.new(0, 0, 10), Vector3.zero, 5),
			Vector3.new(0, 0, 5)
		)
	end)

	it("se adelanta a donde estará el objetivo", function()
		-- 10 m a 10 m/s = 1 s: el objetivo, a 1 m/s hacia +X, estará en (1, 0, 10)
		local velocity = ProjectileMath.Launch(Vector3.zero, Vector3.new(0, 0, 10), Vector3.new(1, 0, 0), 10)
		expectVector(velocity, Vector3.new(1, 0, 10).Unit * 10)
	end)

	it("el adelanto ignora la velocidad vertical del objetivo", function()
		local velocity = ProjectileMath.Launch(Vector3.zero, Vector3.new(0, 0, 10), Vector3.new(0, 5, 0), 10)
		expectVector(velocity, Vector3.new(0, 0, 10))
	end)

	it("con el objetivo encima del origen no tiene dirección", function()
		expectVector(ProjectileMath.Launch(Vector3.one, Vector3.one, Vector3.zero, 10), Vector3.zero)
	end)

	it("toca dentro de su radio", function()
		expect(ProjectileMath.Hits(Vector3.zero, 0.3, Vector3.new(0.29, 0, 0))).toBe(true)
		expect(ProjectileMath.Hits(Vector3.zero, 0.3, Vector3.new(0.31, 0, 0))).toBe(false)
	end)

	it("el punto más cercano de una caja", function()
		local center, size = Vector3.zero, Vector3.new(4, 4, 4)
		expectVector(
			ProjectileMath.ClosestPointOnBox(Vector3.new(0, 0, 10), center, size),
			Vector3.new(0, 0, 2)
		)
		expectVector(
			ProjectileMath.ClosestPointOnBox(Vector3.new(1, -1, 0.5), center, size),
			Vector3.new(1, -1, 0.5)
		)
	end)
end)
