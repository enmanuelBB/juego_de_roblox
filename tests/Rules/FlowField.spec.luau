-- Tests nuevos (no vienen de Unity): el campo de flujo que guía a la horda hasta el portón (prototipo de la fase 2).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local FlowField = require(ReplicatedStorage.Shared.Rules.FlowField)

-- Mapa de 40 x 40 con la meta al sur (z = -20) y celdas de 2.
local function openField(blocked: { FlowField.Rect }?)
	return FlowField.new({
		Min = Vector2.new(-20, -20),
		Max = Vector2.new(20, 20),
		CellSize = 2,
		Blocked = blocked or {},
		Goals = { { Min = Vector2.new(-4, -20), Max = Vector2.new(4, -18) } },
	})
end

describe("FlowField", function()
	it("en campo abierto, lejos de la meta, apunta hacia ella", function()
		local field = openField()
		local dir = field:Direction(Vector2.new(0, 15))
		expect(dir.Y < -0.9).toBe(true) -- va al sur
		expect(math.abs(dir.Magnitude - 1) < 1e-4).toBe(true)
	end)

	it("desde un costado, apunta en diagonal hacia la meta", function()
		local dir = openField():Direction(Vector2.new(16, 10))
		expect(dir.X < 0).toBe(true)
		expect(dir.Y < 0).toBe(true)
	end)

	it("en la meta no hay que moverse", function()
		expect(openField():Direction(Vector2.new(0, -19))).toEqual(Vector2.zero)
	end)

	it("la distancia baja al acercarse a la meta", function()
		local field = openField()
		local far = field:Distance(Vector2.new(0, 15)) :: number
		local near = field:Distance(Vector2.new(0, 0)) :: number
		expect(near < far).toBe(true)
		expect(field:Distance(Vector2.new(0, -19))).toBe(0)
	end)

	it("rodea un obstáculo que tapa el camino recto", function()
		-- Pared de lado a lado salvo un hueco a la derecha (x > 14).
		local field = openField({ { Min = Vector2.new(-20, -2), Max = Vector2.new(14, 2) } })
		local dir = field:Direction(Vector2.new(0, 10))
		expect(dir.X > 0).toBe(true) -- se desvía hacia el hueco
		-- Siguiendo el campo se llega a la meta.
		local pos = Vector2.new(0, 10)
		for _ = 1, 200 do
			pos += field:Direction(pos) * 1
		end
		expect(field:Distance(pos)).toBe(0)
	end)

	it("dentro de un obstáculo o fuera del mapa no da dirección", function()
		local field = openField({ { Min = Vector2.new(-6, 4), Max = Vector2.new(6, 8) } })
		expect(field:Direction(Vector2.new(0, 6))).toEqual(Vector2.zero)
		expect(field:Direction(Vector2.new(100, 100))).toEqual(Vector2.zero)
		expect(field:Distance(Vector2.new(100, 100))).toBe(nil)
	end)

	it("el margen agranda los obstáculos (el cuerpo del enemigo no los roza)", function()
		local rect = { Min = Vector2.new(-6, 4), Max = Vector2.new(6, 8) }
		local tight = openField({ rect })
		local padded = FlowField.new({
			Min = Vector2.new(-20, -20),
			Max = Vector2.new(20, 20),
			CellSize = 2,
			Blocked = { rect },
			Goals = { { Min = Vector2.new(-4, -20), Max = Vector2.new(4, -18) } },
			Margin = 2,
		})
		expect(tight:Distance(Vector2.new(0, 9.5))).never.toBe(nil)
		expect(padded:Distance(Vector2.new(0, 9.5))).toBe(nil)
	end)
end)
