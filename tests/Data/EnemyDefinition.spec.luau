-- Tamaño de los enemigos en Roblox (nuevo, no viene de Unity): lo usan el servidor (validar impactos, golpes) y el
-- cliente (dibujarlos y apuntarles), así que tiene que salir de un solo lugar. Escala del prototipo de la fase 2.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local GameData = require(ReplicatedStorage.Shared.Data.GameData)
local EnemyDefinition = require(ReplicatedStorage.Shared.Data.EnemyDefinition)

describe("EnemyDefinition (tamaño)", function()
	it("escala 1 los normales, 1,5 los minijefes y 2 los jefes", function()
		expect(EnemyDefinition.BodyScale(GameData.New("EnemyDefinition", { tier = "Normal" }))).toBe(1)
		expect(EnemyDefinition.BodyScale(GameData.New("EnemyDefinition", { tier = "MiniBoss" }))).toBe(1.5)
		expect(EnemyDefinition.BodyScale(GameData.New("EnemyDefinition", { tier = "Boss" }))).toBe(2)
	end)

	it("el radio de impacto es la mitad del alto (0,8 m) por la escala", function()
		expect(EnemyDefinition.HitRadiusMeters(GameData.New("EnemyDefinition", { tier = "Normal" }))).toBe(
			0.8
		)
		expect(EnemyDefinition.HitRadiusMeters(GameData.New("EnemyDefinition", { tier = "Boss" }))).toBe(1.6)
	end)

	it("el cuerpo mide 1 x 1,6 x 1 m por la escala", function()
		local size = EnemyDefinition.BodySizeMeters(GameData.New("EnemyDefinition", { tier = "MiniBoss" }))
		expect(size).toEqual(Vector3.new(1.5, 2.4, 1.5))
	end)
end)
