-- Nuevo en Roblox (no viene de Unity): tope de peticiones por segundo de cada jugador y validación de los tipos que
-- llegan por los RemoteEvents (un cliente puede mandar cualquier cosa).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local RateLimiter = require(ReplicatedStorage.Shared.Rules.RateLimiter)

describe("RateLimiter", function()
	it("deja pasar la ráfaga y después corta", function()
		local limiter = RateLimiter.new(15, 5)
		for _ = 1, 5 do
			expect(limiter:Allow(0)).toBe(true)
		end
		expect(limiter:Allow(0)).toBe(false)
	end)

	it("se recupera a su ritmo", function()
		local limiter = RateLimiter.new(15, 5)
		for _ = 1, 5 do
			limiter:Allow(0)
		end
		expect(limiter:Allow(1 / 15)).toBe(true)
		expect(limiter:Allow(1 / 15)).toBe(false)
	end)

	it("IsFiniteVector solo acepta Vector3 con números finitos", function()
		expect(RateLimiter.IsFiniteVector(Vector3.new(1, 2, 3))).toBe(true)
		expect(RateLimiter.IsFiniteVector(Vector3.new(0 / 0, 0, 0))).toBe(false)
		expect(RateLimiter.IsFiniteVector(Vector3.new(0, math.huge, 0))).toBe(false)
		expect(RateLimiter.IsFiniteVector(Vector3.new(0, 0, -math.huge))).toBe(false)
		expect(RateLimiter.IsFiniteVector("texto")).toBe(false)
		expect(RateLimiter.IsFiniteVector(nil)).toBe(false)
	end)

	it("IsSlot solo acepta enteros de 1 a 3", function()
		expect(RateLimiter.IsSlot(1)).toBe(true)
		expect(RateLimiter.IsSlot(3)).toBe(true)
		expect(RateLimiter.IsSlot(0)).toBe(false)
		expect(RateLimiter.IsSlot(4)).toBe(false)
		expect(RateLimiter.IsSlot(1.5)).toBe(false)
		expect(RateLimiter.IsSlot("1")).toBe(false)
		expect(RateLimiter.IsSlot(0 / 0)).toBe(false)
	end)

	it("IsEnemyId acepta nil o un entero de 1 a 65535", function()
		expect(RateLimiter.IsEnemyId(nil)).toBe(true)
		expect(RateLimiter.IsEnemyId(1)).toBe(true)
		expect(RateLimiter.IsEnemyId(65535)).toBe(true)
		expect(RateLimiter.IsEnemyId(0)).toBe(false)
		expect(RateLimiter.IsEnemyId(65536)).toBe(false)
		expect(RateLimiter.IsEnemyId(2.5)).toBe(false)
		expect(RateLimiter.IsEnemyId("3")).toBe(false)
	end)
end)
