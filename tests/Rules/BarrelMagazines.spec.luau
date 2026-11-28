-- Traducido de Assets/Tests/EditMode/BarrelMagazinesTests.cs (Unity).
-- En Luau los cañones se numeran desde 1 (en C#, desde 0) y "ninguno" es nil (en C#, -1).
-- TryFire devuelve (true, cañón) o (false, nil) en vez del parámetro `out` de C#.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local BarrelMagazines = require(ReplicatedStorage.Shared.Rules.BarrelMagazines)

describe("BarrelMagazines", function()
	it("empieza lleno en todos los cañones", function()
		local m = BarrelMagazines.new(2, 12)

		expect(m:Barrels()).toBe(2)
		expect(m:AmmoOf(1)).toBe(12)
		expect(m:AmmoOf(2)).toBe(12)
		expect(m:Total()).toBe(24)
		expect(m:IsFull()).toBe(true)
		expect(m:IsEmpty()).toBe(false)
	end)

	it("los disparos se turnan entre cañones, una bala cada uno", function()
		local m = BarrelMagazines.new(2, 12)

		local ok1, first = m:TryFire()
		expect(ok1).toBe(true)
		expect(first).toBe(1)
		expect(m:AmmoOf(1)).toBe(11)
		expect(m:AmmoOf(2)).toBe(12) -- el segundo cargador no se toca en el primer disparo

		local ok2, second = m:TryFire()
		expect(ok2).toBe(true)
		expect(second).toBe(2)
		expect(m:AmmoOf(1)).toBe(11)
		expect(m:AmmoOf(2)).toBe(11)

		local ok3, third = m:TryFire()
		expect(ok3).toBe(true)
		expect(third).toBe(1) -- vuelve a empezar por el primero
		expect(m:AmmoOf(1)).toBe(10)
	end)

	it("cada disparo gasta exactamente una bala, así que 24 disparos vacían los dos cargadores", function()
		local m = BarrelMagazines.new(2, 12)

		for shot = 1, 24 do
			expect((m:TryFire())).toBe(true)
			expect(m:Total()).toBe(24 - shot)
		end

		expect(m:IsEmpty()).toBe(true)
		local ok, barrel = m:TryFire()
		expect(ok).toBe(false)
		expect(barrel).toBe(nil)
	end)

	it("después de un número par de disparos los dos cañones tienen las mismas balas", function()
		local m = BarrelMagazines.new(2, 12)

		for _ = 1, 10 do
			m:TryFire()
		end

		expect(m:AmmoOf(1)).toBe(7)
		expect(m:AmmoOf(2)).toBe(7)
	end)

	it("cuando un cañón se vacía, el otro sigue disparando solo", function()
		local m = BarrelMagazines.new(2, 2)

		-- Tres disparos (cañón 1, cañón 2, cañón 1) dejan el primer cargador vacío y una bala en el segundo.
		m:TryFire() -- cañón 1: le queda 1
		m:TryFire() -- cañón 2: le queda 1
		m:TryFire() -- cañón 1: le queda 0
		expect(m:AmmoOf(1)).toBe(0)
		expect(m:AmmoOf(2)).toBe(1)

		local ok, barrel = m:TryFire()
		expect(ok).toBe(true)
		expect(barrel).toBe(2)
		expect(m:IsEmpty()).toBe(true)
	end)

	it("tres cañones rotan en orden", function()
		local m = BarrelMagazines.new(3, 2)
		local order = {}

		for _ = 1, 6 do
			local ok, barrel = m:TryFire()
			expect(ok).toBe(true)
			table.insert(order, barrel)
		end

		expect(order).toEqual({ 1, 2, 3, 1, 2, 3 })
		expect(m:IsEmpty()).toBe(true)
	end)

	it("Refill llena todo y vuelve a empezar el turno", function()
		local m = BarrelMagazines.new(2, 12)
		for _ = 1, 7 do
			m:TryFire()
		end
		expect(m:IsFull()).toBe(false)
		expect(m:NextBarrel()).toBe(2) -- 7 disparos: el siguiente es el segundo cañón

		m:Refill()

		expect(m:IsFull()).toBe(true)
		expect(m:Total()).toBe(24)
		expect(m:NextBarrel()).toBe(1)
	end)

	it("IsFull es falso si a cualquier cañón le falta una bala", function()
		local m = BarrelMagazines.new(2, 12)

		m:TryFire()

		expect(m:IsFull()).toBe(false) -- solo se gastó una bala, pero ya se puede recargar
	end)

	it("con un solo cañón se comporta como un cargador común", function()
		local m = BarrelMagazines.new(1, 12)

		for _ = 1, 12 do
			local ok, barrel = m:TryFire()
			expect(ok and barrel == 1).toBe(true)
		end

		expect(m:IsEmpty()).toBe(true)
		expect((m:TryFire())).toBe(false)
	end)

	it("menos de un cañón cuenta como uno", function()
		expect(BarrelMagazines.new(0, 12):Barrels()).toBe(1)
		expect(BarrelMagazines.new(-3, 12):Barrels()).toBe(1)
	end)

	it("Snapshot es una copia", function()
		local m = BarrelMagazines.new(2, 12)
		local copy = m:Snapshot()

		copy[1] = 0

		expect(m:AmmoOf(1)).toBe(12)
	end)
end)
