-- Nuevo en Roblox (no viene de Unity): en Unity el disparo era un Physics.Raycast contra los colliders de los
-- enemigos; aquí los enemigos son posiciones sin piezas, así que el rayo se calcula contra una esfera por enemigo.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local RaySphere = require(ReplicatedStorage.Shared.Rules.RaySphere)

local ORIGIN = Vector3.new(0, 0, 0)
local FORWARD = Vector3.new(0, 0, 1)

describe("RaySphere", function()
	it("da la distancia hasta el borde de la esfera", function()
		expect(RaySphere.Cast(ORIGIN, FORWARD, Vector3.new(0, 0, 10), 1)).toBeCloseTo(9, 5)
	end)

	it("no toca una esfera que está detrás", function()
		expect(RaySphere.Cast(ORIGIN, FORWARD, Vector3.new(0, 0, -10), 1)).toBeNil()
	end)

	it("no toca una esfera que queda a un costado", function()
		expect(RaySphere.Cast(ORIGIN, FORWARD, Vector3.new(3, 0, 10), 1)).toBeNil()
	end)

	it("con el origen dentro de la esfera da 0", function()
		expect(RaySphere.Cast(ORIGIN, FORWARD, Vector3.new(0, 0, 0.5), 1)).toBe(0)
	end)

	it("con la dirección cero no toca nada", function()
		expect(RaySphere.Cast(ORIGIN, Vector3.zero, Vector3.new(0, 0, 10), 1)).toBeNil()
	end)

	it("una dirección sin normalizar da lo mismo", function()
		expect(RaySphere.Cast(ORIGIN, Vector3.new(0, 0, 5), Vector3.new(0, 0, 10), 1)).toBeCloseTo(9, 5)
	end)
end)
