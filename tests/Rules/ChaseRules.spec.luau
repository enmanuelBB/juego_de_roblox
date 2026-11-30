-- Traducido de ChooseTarget de Assets/Scripts/Gameplay/Enemies/EnemyAI.cs (Unity), para varios jugadores (en Unity
-- no tenía tests propios). Unidades: las que pase el que llama (aquí, studs).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local ChaseRules = require(ReplicatedStorage.Shared.Rules.ChaseRules)

local DEF = { detectionRange = 28, directionTolerance = 0, chaseGiveUpTime = 5, giveUpCooldown = 3 }
local ENEMY = Vector3.new(0, 0, 50)
local GATE = Vector3.new(0, 0, -100)

describe("ChaseRules", function()
	it("persigue a un jugador delante y cerca", function()
		local chase = ChaseRules.new()
		expect(chase:Choose(0.1, 0, ENEMY, GATE, { Vector3.new(0, 0, 30) }, DEF)).toBe(1)
	end)

	it("no persigue a uno fuera del alcance de detección", function()
		local chase = ChaseRules.new()
		expect(chase:Choose(0.1, 0, ENEMY, GATE, { Vector3.new(0, 0, 20) }, DEF)).toBeNil()
	end)

	it("no persigue a uno que está detrás (anti-kiting)", function()
		local chase = ChaseRules.new()
		expect(chase:Choose(0.1, 0, ENEMY, GATE, { Vector3.new(0, 0, 60) }, DEF)).toBeNil()
	end)

	it("entre varios elige al más cercano", function()
		local chase = ChaseRules.new()
		local players = { Vector3.new(0, 0, 30), Vector3.new(0, 0, 40) }
		expect(chase:Choose(0.1, 0, ENEMY, GATE, players, DEF)).toBe(2)
	end)

	it("solo cuenta el plano horizontal", function()
		local chase = ChaseRules.new()
		expect(chase:Choose(0.1, 0, ENEMY, GATE, { Vector3.new(0, 50, 40) }, DEF)).toBe(1)
	end)

	it("se cansa a los 5 s, lo ignora 3 s y vuelve a perseguir", function()
		local chase = ChaseRules.new()
		local player = { Vector3.new(0, 0, 40) }
		for t = 1, 4 do
			expect(chase:Choose(1, t, ENEMY, GATE, player, DEF)).toBe(1)
		end
		expect(chase:Choose(1, 5, ENEMY, GATE, player, DEF)).toBeNil() -- 5 s persiguiendo: se cansa
		expect(chase:Choose(1, 6, ENEMY, GATE, player, DEF)).toBeNil()
		expect(chase:Choose(1, 7.9, ENEMY, GATE, player, DEF)).toBeNil()
		expect(chase:Choose(1, 8, ENEMY, GATE, player, DEF)).toBe(1) -- pasaron los 3 s
	end)

	it("dejar de tener candidato reinicia el reloj de cansancio", function()
		local chase = ChaseRules.new()
		chase:Choose(4, 4, ENEMY, GATE, { Vector3.new(0, 0, 40) }, DEF)
		chase:Choose(1, 5, ENEMY, GATE, {}, DEF)
		expect(chase:Choose(1, 6, ENEMY, GATE, { Vector3.new(0, 0, 40) }, DEF)).toBe(1)
	end)

	it("sin jugadores va al portón", function()
		local chase = ChaseRules.new()
		expect(chase:Choose(0.1, 0, ENEMY, GATE, {}, DEF)).toBeNil()
	end)
end)
