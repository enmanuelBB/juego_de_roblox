-- Traducido de los tests RowWidths_* y Slot_* de Assets/Tests/EditMode/WavePackTests.cs (Unity).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local PackFormation = require(ReplicatedStorage.Shared.Rules.PackFormation)

-- Devuelve siempre los mismos números "al azar", en orden.
local function sequence(...: number): () -> number
	local values = { ... }
	local i = 0
	return function()
		i += 1
		return values[(i - 1) % #values + 1]
	end
end

local function expectSlot(actual: Vector2, x: number, y: number)
	expect(actual.X).toBeCloseTo(x, 4)
	expect(actual.Y).toBeCloseTo(y, 4)
end

describe("PackFormation.RowWidths", function()
	it("los anchos salen al azar entre el mínimo y el máximo", function()
		expect(PackFormation.RowWidths(2, 3, 5, 100, sequence(0, 0.999))).toEqual({ 3, 5 })
		expect(PackFormation.RowWidths(2, 3, 5, 100, sequence(0.5))).toEqual({ 4, 4 })
	end)

	it("nunca pasan de lo que queda en la oleada", function()
		expect(PackFormation.RowWidths(2, 3, 5, 7, sequence(0.999))).toEqual({ 5, 2 })
		expect(PackFormation.RowWidths(2, 3, 5, 2, sequence(0.5))).toEqual({ 2 })
		expect(PackFormation.RowWidths(2, 3, 5, 0, sequence(0.5))).toEqual({})
	end)

	it("con límites inválidos igual da al menos uno por fila", function()
		expect(PackFormation.RowWidths(2, 0, 0, 10, sequence(0.5))).toEqual({ 1, 1 })
		expect(PackFormation.RowWidths(0, 3, 5, 10, sequence(0))).toEqual({ 3 }) -- al menos una fila
	end)
end)

-- Formación: x = de lado (derecha positiva), y = hacia atrás (lejos de la base). Separación 2,5 m.
-- En Luau el primer enemigo de la manada es el 1 (en C#, el 0).
describe("PackFormation.Slot", function()
	it("una fila de cinco queda centrada, lado a lado", function()
		local rows = { 5 }
		expectSlot(PackFormation.Slot(1, rows, 2.5), -5, 0)
		expectSlot(PackFormation.Slot(3, rows, 2.5), 0, 0)
		expectSlot(PackFormation.Slot(5, rows, 2.5), 5, 0)
	end)

	it("dos filas de distinto ancho, cada una centrada", function()
		local rows = { 5, 3 }
		expectSlot(PackFormation.Slot(1, rows, 2.5), -5, -1.25) -- primera fila, adelante
		expectSlot(PackFormation.Slot(6, rows, 2.5), -2.5, 1.25) -- segunda fila (3), atrás
		expectSlot(PackFormation.Slot(8, rows, 2.5), 2.5, 1.25)
	end)
end)
