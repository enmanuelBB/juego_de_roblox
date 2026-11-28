-- Traducido de Assets/Tests/EditMode/TargetPickerTests.cs (Unity).
-- En Luau los índices empiezan en 1 (en C#, en 0) y "ninguno" es nil (en C#, -1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local TargetPicker = require(ReplicatedStorage.Shared.Rules.TargetPicker)

local function v(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

describe("TargetPicker.NearestIndex", function()
	it("elige el más cercano", function()
		local list = { v(10, 0, 0), v(3, 0, 0), v(6, 0, 0) }
		expect(TargetPicker.NearestIndex(Vector3.zero, list, 25)).toBe(2)
	end)

	it("fuera de alcance devuelve nil", function()
		expect(TargetPicker.NearestIndex(Vector3.zero, { v(30, 0, 0) }, 25)).toBe(nil)
	end)

	it("el alcance exacto cuenta", function()
		expect(TargetPicker.NearestIndex(Vector3.zero, { v(25, 0, 0) }, 25)).toBe(1)
	end)

	it("lista vacía o nil devuelve nil", function()
		expect(TargetPicker.NearestIndex(Vector3.zero, {}, 25)).toBe(nil)
		expect(TargetPicker.NearestIndex(Vector3.zero, nil, 25)).toBe(nil)
	end)

	it("en un empate gana el primero", function()
		expect(TargetPicker.NearestIndex(Vector3.zero, { v(4, 0, 0), v(0, 0, 4) }, 25)).toBe(1)
	end)

	it("la altura se ignora", function()
		expect(TargetPicker.NearestIndex(Vector3.zero, { v(5, 0, 0), v(4, 50, 0) }, 25)).toBe(2)
	end)
end)

describe("TargetPicker.PlanShots", function()
	it("con un enemigo, todos los disparos van a él", function()
		expect(TargetPicker.PlanShots(Vector3.zero, { v(4, 0, 0) }, 25, 3)).toEqual({ 1, 1, 1 })
	end)

	it("con tres enemigos, se golpea del más cercano al más lejano", function()
		local list = { v(9, 0, 0), v(3, 0, 0), v(6, 0, 0) }
		expect(TargetPicker.PlanShots(Vector3.zero, list, 25, 3)).toEqual({ 2, 3, 1 })
	end)

	it("con menos enemigos que disparos, se repite el más cercano", function()
		local list = { v(6, 0, 0), v(3, 0, 0) }
		expect(TargetPicker.PlanShots(Vector3.zero, list, 25, 3)).toEqual({ 2, 1, 2 })
	end)

	it("con más enemigos que disparos, solo los más cercanos", function()
		local list = { v(9, 0, 0), v(3, 0, 0), v(6, 0, 0) }
		expect(TargetPicker.PlanShots(Vector3.zero, list, 25, 1)).toEqual({ 2 })
		expect(TargetPicker.PlanShots(Vector3.zero, list, 25, 2)).toEqual({ 2, 3 })
	end)

	it("ignora los que están fuera de alcance", function()
		local list = { v(40, 0, 0), v(5, 0, 0) }
		expect(TargetPicker.PlanShots(Vector3.zero, list, 25, 2)).toEqual({ 2, 2 })
	end)

	it("sin nada que golpear queda vacío", function()
		expect(#TargetPicker.PlanShots(Vector3.zero, {}, 25, 3)).toBe(0)
		expect(#TargetPicker.PlanShots(Vector3.zero, nil, 25, 3)).toBe(0)
		expect(#TargetPicker.PlanShots(Vector3.zero, { v(40, 0, 0) }, 25, 3)).toBe(0)
	end)

	it("sin disparos queda vacío", function()
		for _, shots in { 0, -2 } do
			expect(#TargetPicker.PlanShots(Vector3.zero, { v(3, 0, 0) }, 25, shots)).toBe(0)
		end
	end)

	it("en un empate se respeta el orden de la lista", function()
		local list = { v(4, 0, 0), v(0, 0, 4) }
		expect(TargetPicker.PlanShots(Vector3.zero, list, 25, 2)).toEqual({ 1, 2 })
	end)
end)
