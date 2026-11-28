-- Traducido de Assets/Tests/EditMode/SpawnAreaTests.cs (Unity).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local SpawnArea = require(ReplicatedStorage.Shared.Rules.SpawnArea)

describe("SpawnArea.PointIn", function()
	it("el medio del cuadrado unidad es el centro", function()
		local p = SpawnArea.PointIn(Vector2.new(10, 90), Vector2.new(52, 12), 0.5, 0.5)
		expect(p.X).toBeCloseTo(10, 4)
		expect(p.Y).toBeCloseTo(90, 4)
	end)

	it("las esquinas son los bordes del rectángulo", function()
		local center = Vector2.new(0, 94)
		local size = Vector2.new(52, 12)
		local low = SpawnArea.PointIn(center, size, 0, 0)
		local high = SpawnArea.PointIn(center, size, 1, 1)
		expect(low.X).toBeCloseTo(-26, 4)
		expect(low.Y).toBeCloseTo(88, 4)
		expect(high.X).toBeCloseTo(26, 4)
		expect(high.Y).toBeCloseTo(100, 4)
	end)

	it("números al azar fuera de 0 a 1 quedan dentro del rectángulo", function()
		local p = SpawnArea.PointIn(Vector2.zero, Vector2.new(10, 4), 7, -3)
		expect(p.X).toBeCloseTo(5, 4)
		expect(p.Y).toBeCloseTo(-2, 4)
	end)

	it("un tamaño negativo cuenta como su valor absoluto", function()
		local p = SpawnArea.PointIn(Vector2.zero, Vector2.new(-10, -4), 1, 1)
		expect(p.X).toBeCloseTo(5, 4)
		expect(p.Y).toBeCloseTo(2, 4)
	end)

	it("con tamaño cero siempre devuelve el centro", function()
		expect(SpawnArea.PointIn(Vector2.new(3, 4), Vector2.zero, 0.2, 0.9)).toEqual(Vector2.new(3, 4))
	end)

	it("todos los puntos de una grilla caen dentro del rectángulo", function()
		local center = Vector2.new(-4, 60)
		local size = Vector2.new(52, 12)
		for i = 0, 20 do
			for j = 0, 20 do
				local p = SpawnArea.PointIn(center, size, i / 20, j / 20)
				expect(p.X >= center.X - 26 - 0.0001 and p.X <= center.X + 26 + 0.0001).toBe(true)
				expect(p.Y >= center.Y - 6 - 0.0001 and p.Y <= center.Y + 6 + 0.0001).toBe(true)
			end
		end
	end)

	it("reparte los puntos por todo el ancho", function()
		-- 10 puntos con u distinto reparten de un lado al otro, no se amontonan en el centro.
		local min, max = math.huge, -math.huge
		for i = 0, 9 do
			local x = SpawnArea.PointIn(Vector2.zero, Vector2.new(52, 12), i / 9, 0.5).X
			min = math.min(min, x)
			max = math.max(max, x)
		end
		expect(max - min).toBeCloseTo(52, 3)
	end)
end)
