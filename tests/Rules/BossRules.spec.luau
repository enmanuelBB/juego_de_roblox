-- Traducido de Assets/Tests/EditMode/BossRulesTests.cs (Unity), salvo los de oleadas de jefe (WaveBuilder.spec).
-- En Luau las habilidades de un jefe se numeran desde 1 (en C#, desde 0).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local GameData = require(ReplicatedStorage.Shared.Data.GameData)
local EnemyDefinition = require(ReplicatedStorage.Shared.Data.EnemyDefinition)
local BossRules = require(ReplicatedStorage.Shared.Rules.BossRules)
local AbilityTimers = BossRules.AbilityTimers
local BossPhaseState = BossRules.BossPhaseState

local function window(kind: string, min: number, max: number)
	return GameData.New("BossAbility", { kind = kind, minHealthFraction = min, maxHealthFraction = max })
end

describe("BossRules: ventanas de fase", function()
	it("la primera fase va por encima de la mitad", function()
		for _, fraction in { 1, 0.75, 0.51 } do
			expect(BossRules.IsActive(window("Summon", 0.5, 1), fraction)).toBe(true)
			expect(BossRules.IsActive(window("Summon", 0, 0.5), fraction)).toBe(false)
		end
	end)

	it("la segunda fase va de la mitad para abajo", function()
		for _, fraction in { 0.5, 0.25, 0.01 } do
			expect(BossRules.IsActive(window("Summon", 0, 0.5), fraction)).toBe(true)
			expect(BossRules.IsActive(window("Summon", 0.5, 1), fraction)).toBe(false)
		end
	end)

	it("de dos fases seguidas hay exactamente una activa con cualquier vida", function()
		local first = window("Shoot", 0.5, 1)
		local second = window("Shoot", 0, 0.5)
		for i = 1, 100 do
			local fraction = i / 100
			local a = BossRules.IsActive(first, fraction)
			local b = BossRules.IsActive(second, fraction)
			expect(a ~= b).toBe(true) -- debe haber una sola fase activa
		end
	end)

	it("muerto, nada está activo", function()
		expect(BossRules.IsActive(window("Charge", 0, 1), 0)).toBe(false)
	end)

	it("la ventana por defecto siempre está activa", function()
		local ability = GameData.New("BossAbility")
		expect(BossRules.IsActive(ability, 1)).toBe(true)
		expect(BossRules.IsActive(ability, 0.2)).toBe(true)
	end)
end)

describe("BossRules: disparos únicos (enfurecer)", function()
	it("se dispara cuando la vida llega al umbral", function()
		local enrage = window("Enrage", 0, 0.5)
		expect(BossRules.Triggered(enrage, 0.6)).toBe(false)
		expect(BossRules.Triggered(enrage, 0.5)).toBe(true)
		expect(BossRules.Triggered(enrage, 0.2)).toBe(true)
	end)

	it("cada habilidad se dispara una sola vez", function()
		local state = BossPhaseState.new()
		expect(state:TryFireOnce(3)).toBe(true)
		expect(state:TryFireOnce(3)).toBe(false)
		expect(state:TryFireOnce(4)).toBe(true)
	end)

	it("Reset permite dispararlas otra vez", function()
		local state = BossPhaseState.new()
		state:TryFireOnce(1)
		state.ReviveUsed = true
		state:Reset()
		expect(state:TryFireOnce(1)).toBe(true)
		expect(state.ReviveUsed).toBe(false)
	end)
end)

describe("BossRules: resurrección", function()
	it("la vida al resucitar es la fracción configurada de la vida máxima", function()
		local revive = GameData.New("BossAbility", { kind = "Revive", reviveHealth = 0.5 })
		expect(BossRules.ReviveHealth(4500, revive)).toBe(2250)
	end)

	it("redondea hacia arriba y nunca es cero", function()
		local revive = GameData.New("BossAbility", { kind = "Revive", reviveHealth = 0.5 })
		expect(BossRules.ReviveHealth(3, revive)).toBe(2)
		expect(BossRules.ReviveHealth(1, GameData.New("BossAbility", { reviveHealth = 0 }))).toBe(1)
	end)
end)

describe("BossRules: embestida", function()
	it("apunta al jugador solo si está al alcance", function()
		expect(BossRules.ChargeTargetsPlayer(12, 30)).toBe(true)
		expect(BossRules.ChargeTargetsPlayer(30, 30)).toBe(true)
		expect(BossRules.ChargeTargetsPlayer(30.1, 30)).toBe(false)
	end)
end)

describe("AbilityTimers", function()
	it("una habilidad toca solo después de su espera", function()
		local timers = AbilityTimers.new(3)
		timers:Schedule(2, 10, 8)
		expect(timers:Due(2, 17.9)).toBe(false)
		expect(timers:Due(2, 18)).toBe(true)
		expect(timers:Due(2, 99)).toBe(true)
	end)

	it("cada habilidad tiene su propio reloj", function()
		local timers = AbilityTimers.new(2)
		timers:Schedule(1, 0, 5)
		timers:Schedule(2, 0, 20)
		expect(timers:Due(1, 6)).toBe(true)
		expect(timers:Due(2, 6)).toBe(false)
	end)

	it("una habilidad fuera de rango nunca toca", function()
		local timers = AbilityTimers.new(1)
		expect(timers:Due(6, 100)).toBe(false)
		expect(function()
			timers:Schedule(6, 0, 1)
		end).never.toThrow()
	end)
end)

describe("EnemyDefinition", function()
	it("el nivel decide si es jefe", function()
		local def = GameData.New("EnemyDefinition")
		expect(EnemyDefinition.IsBoss(def)).toBe(false)
		def.tier = "MiniBoss"
		expect(EnemyDefinition.IsBoss(def)).toBe(true)
		def.tier = "Boss"
		expect(EnemyDefinition.IsBoss(def)).toBe(true)
	end)
end)
