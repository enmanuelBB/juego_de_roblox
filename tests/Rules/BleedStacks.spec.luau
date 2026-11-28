-- Traducido de Assets/Tests/EditMode/BleedStacksTests.cs y de los tests de sangrado de AlucardTreeTests.cs (Unity).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local BleedStacks = require(ReplicatedStorage.Shared.Rules.BleedStacks)

describe("BleedStacks", function()
	it("recién creado no sangra", function()
		local bleed = BleedStacks.new()
		expect(bleed:IsBleeding()).toBe(false)
		expect(bleed:Advance(5)).toBe(0)
		expect(bleed:Intensity()).toBe(0)
	end)

	it("Add se detiene en el tope", function()
		local bleed = BleedStacks.new()
		expect(bleed:Add(3, 5)).toBe(3)
		expect(bleed:Add(10, 5)).toBe(2) -- solo caben 2 más
		expect(bleed:Stacks()).toBe(5)
		expect(bleed:Add(1, 5)).toBe(0) -- al tope no suma
	end)

	it("Add con cero o negativo no hace nada", function()
		local bleed = BleedStacks.new()
		expect(bleed:Add(0, 5)).toBe(0)
		expect(bleed:Add(-2, 5)).toBe(0)
		expect(bleed:IsBleeding()).toBe(false)
	end)

	it("subir el tope deja entrar más pilas", function()
		local bleed = BleedStacks.new()
		bleed:Add(10, 5)
		expect(bleed:Stacks()).toBe(5)

		bleed:Add(10, 9)
		expect(bleed:Stacks()).toBe(9)
	end)

	it("el primer tick llega un segundo después de la primera pila", function()
		local bleed = BleedStacks.new()
		bleed:Add(1, 5)

		expect(bleed:Advance(0.9)).toBe(0)
		expect(bleed:Advance(0.2)).toBe(1)
	end)

	it("Advance guarda lo que sobra entre ticks", function()
		local bleed = BleedStacks.new()
		bleed:Add(1, 5)

		local ticks = 0
		for _ = 1, 30 do
			ticks += bleed:Advance(0.1)
		end

		expect(ticks).toBe(3) -- 3 s de juego = 3 ticks
	end)

	it("sumar más pilas no reinicia el reloj", function()
		local bleed = BleedStacks.new()
		bleed:Add(1, 5)
		bleed:Advance(0.8)

		bleed:Add(1, 5)

		expect(bleed:Advance(0.2)).toBe(1)
	end)

	it("una pausa larga da varios ticks", function()
		local bleed = BleedStacks.new()
		bleed:Add(2, 5)
		expect(bleed:Advance(3.5)).toBe(3)
	end)

	it("TickDamage es pilas por daño de cada pila", function()
		local bleed = BleedStacks.new()
		bleed:Add(4, 5)
		expect(bleed:TickDamage(2)).toBe(8)
		expect(bleed:TickDamage(1)).toBe(4)
	end)

	it("Intensity crece con las pilas hasta el tope", function()
		local bleed = BleedStacks.new()
		bleed:Add(1, 4)
		expect(bleed:Intensity()).toBeCloseTo(0.25, 3)
		bleed:Add(3, 4)
		expect(bleed:Intensity()).toBeCloseTo(1, 3)
	end)

	it("Clear quita todo y vuelve al tope base", function()
		local bleed = BleedStacks.new()
		bleed:Add(5, 12)
		bleed:Advance(0.5)

		bleed:Clear()

		expect(bleed:IsBleeding()).toBe(false)
		expect(bleed:Cap()).toBe(BleedStacks.BaseCap)
		bleed:Add(1, 5)
		expect(bleed:Advance(0.9)).toBe(0) -- el reloj también se reinició
	end)

	it("DamagePerStack es el 10% de la bala, con un mínimo de 1", function()
		local cases = { { 10, 1 }, { 4, 1 }, { 1, 1 }, { 14, 1 }, { 15, 2 }, { 20, 2 }, { 100, 10 } }
		for _, case in cases do
			expect(BleedStacks.DamagePerStack(case[1])).toBe(case[2])
		end
	end)

	it("CapForLevel empieza en cinco y crece uno por nivel", function()
		local cases = { { 1, 5 }, { 2, 6 }, { 15, 19 }, { 0, 5 } }
		for _, case in cases do
			expect(BleedStacks.CapForLevel(case[1])).toBe(case[2])
		end
	end)

	-- De AlucardTreeTests.cs
	it("DamagePerStack suma la fracción del árbol", function()
		expect(BleedStacks.DamagePerStack(100)).toBe(10)
		expect(BleedStacks.DamagePerStack(100, 0)).toBe(10)
		expect(BleedStacks.DamagePerStack(100, 0.02)).toBe(12)
		expect(BleedStacks.DamagePerStack(100, 0.05)).toBe(15)
		expect(BleedStacks.DamagePerStack(1, 0.05)).toBe(1)
	end)

	-- De AlucardTreeTests.cs
	it("la hemorragia salta una vez, al llegar al tope", function()
		local bleed = BleedStacks.new()
		bleed:Add(3, 5)
		expect(bleed:TryHemorrhage()).toBe(false) -- aún no llega al tope

		bleed:Add(2, 5)
		expect(bleed:TryHemorrhage()).toBe(true)
		expect(bleed:TryHemorrhage()).toBe(false) -- una sola vez por enemigo

		bleed:Clear()
		bleed:Add(5, 5)
		expect(bleed:TryHemorrhage()).toBe(true) -- al reutilizar el enemigo del pool vuelve a valer
	end)
end)
