-- Traducido de Assets/Tests/EditMode/EnemyStackRulesTests.cs (Unity).
-- En Luau los enemigos se numeran desde 1 y "nadie lo bloquea" es nil (en C#, -1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local EnemyStackRules = require(ReplicatedStorage.Shared.Rules.EnemyStackRules)

local OVERLAP = 0.8
local MAX_LIFT = 8

type BodyOptions = { lift: number?, priority: number?, climbs: boolean?, supports: boolean? }

-- Enemigo de 1,6 m (radio 0,8) en el suelo.
local function body(x: number, z: number, options: BodyOptions?): EnemyStackRules.StackBody
	local o: BodyOptions = options or {}
	return {
		Position = Vector2.new(x, z),
		Radius = 0.8,
		Height = 1.6,
		Lift = o.lift or 0,
		Priority = o.priority or 0,
		CanClimb = if o.climbs == nil then true else o.climbs,
		CanSupport = if o.supports == nil then true else o.supports,
	}
end

local function lifts(...: EnemyStackRules.StackBody): { number }
	local bodies = { ... }
	local result = {}
	EnemyStackRules.TargetLifts(bodies, OVERLAP, MAX_LIFT, result)
	return result
end

describe("EnemyStackRules.TargetLifts", function()
	it("lejos, los dos se quedan en el suelo", function()
		local result = lifts(body(0, 0), body(5, 0))
		expect(result[1]).toBe(0)
		expect(result[2]).toBe(0)
	end)

	it("superpuestos, el más lejos de su objetivo se sube encima", function()
		-- Prioridad = distancia a su objetivo: el más cercano queda abajo.
		local result = lifts(body(0, 0, { priority = 5 }), body(0.5, 0, { priority = 2 }))
		expect(result[1]).toBeCloseTo(1.6, 4)
		expect(result[2]).toBe(0)
	end)

	it("si solo se rozan en el borde, no se sube", function()
		-- 0,8 x (0,8 + 0,8) = 1,28 m: a 1,4 m solo se rozan.
		local result = lifts(body(0, 0, { priority = 5 }), body(1.4, 0, { priority = 2 }))
		expect(result[1]).toBe(0)
	end)

	it("tres en el mismo lugar hacen una torre", function()
		local result = lifts(
			body(0, 0, { priority = 1 }),
			body(0.2, 0, { priority = 2 }),
			body(0.1, 0.1, { priority = 3 })
		)
		expect(result[1]).toBe(0)
		expect(result[2]).toBeCloseTo(1.6, 4)
		expect(result[3]).toBeCloseTo(3.2, 4)
	end)

	it("el que ya está arriba se queda arriba aunque esté más cerca de su objetivo", function()
		-- La altura actual manda sobre la prioridad: así no se intercambian en cada fotograma.
		local result = lifts(body(0, 0, { lift = 1.6, priority = 1 }), body(0.3, 0, { priority = 9 }))
		expect(result[1]).toBeCloseTo(1.6, 4)
		expect(result[2]).toBe(0)
	end)

	it("si el apoyo se va, el de arriba cae", function()
		local result = lifts(body(0, 0, { lift = 1.6 }), body(4, 0))
		expect(result[1]).toBe(0)
	end)

	it("el que no trepa se queda abajo, pero se le pueden subir encima", function()
		-- Un jefe no trepa, pero otro puede subirse a él.
		local boss = {
			Position = Vector2.zero,
			Radius = 1.5,
			Height = 3,
			Lift = 0,
			Priority = 9,
			CanClimb = false,
			CanSupport = true,
		}
		local result = lifts(boss, body(0.5, 0, { priority = 10 }))
		expect(result[1]).toBe(0)
		expect(result[2]).toBeCloseTo(3, 4)
	end)

	it("el que no sirve de apoyo se ignora", function()
		-- Un volador ni trepa ni sirve de apoyo.
		local result = lifts(
			body(0, 0, { priority = 1, climbs = false, supports = false }),
			body(0.2, 0, { priority = 2 })
		)
		expect(result[2]).toBe(0)
	end)

	it("la torre tiene tope", function()
		local bodies = {}
		for i = 0, 7 do
			table.insert(bodies, body(0, 0, { priority = i }))
		end
		local result = {}
		EnemyStackRules.TargetLifts(bodies, OVERLAP, 7, result)
		-- Nadie apoya los pies por encima del tope (7 m): el más alto queda en 6,4 (sobre cuatro pisos de 1,6).
		local highest = 0
		for _, lift in result do
			expect(lift <= 7).toBe(true)
			highest = math.max(highest, lift)
		end
		expect(highest).toBeCloseTo(6.4, 4)
	end)

	it("con la columna llena, el siguiente no pasa del tope y sabe quién lo bloquea", function()
		-- Tope 3 m: el segundo apoya los pies a 1,6; el tercero tendría que apoyarlos a 3,2 y no puede.
		local bodies =
			{ body(0, 0, { priority = 1 }), body(0.1, 0, { priority = 2 }), body(0.2, 0, { priority = 3 }) }
		local result, blockedBy = {}, {}
		EnemyStackRules.TargetLifts(bodies, OVERLAP, 3, result, #bodies, blockedBy)
		expect(result[2]).toBeCloseTo(1.6, 4)
		expect(result[3]).toBeCloseTo(1.6, 4) -- se queda a la altura que sí cabe
		expect(blockedBy[1]).toBe(nil)
		expect(blockedBy[2]).toBe(nil)
		expect(blockedBy[3]).toBe(2) -- lo bloquea el de arriba de la columna: se lo empuja lejos de él
	end)
end)

describe("EnemyStackRules.Step", function()
	it("sube y cae a sus velocidades", function()
		expect(EnemyStackRules.Step(0, 1.6, 0.1, 6, 10)).toBeCloseTo(0.6, 4)
		expect(EnemyStackRules.Step(1.6, 0, 0.1, 6, 10)).toBeCloseTo(0.6, 4)
		expect(EnemyStackRules.Step(1.5, 1.6, 0.1, 6, 10)).toBeCloseTo(1.6, 4) -- no se pasa
	end)
end)
