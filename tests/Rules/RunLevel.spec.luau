-- Nivel de partida estilo LoL (fase 6, proyecto 2, decisión del usuario): cada partida empieza en nivel 1 con Q/E/F
-- bloqueadas y 1 punto; la XP sube el nivel y cada nivel da 1 punto. Los rangos usan las reglas de Progression
-- (traducidas de Unity), con la curva de partida 100 + 50 x (nivel - 1) y tope en el nivel 18.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local Shared = ReplicatedStorage.Shared
local RunLevel = require(Shared.Rules.RunLevel)
local Progression = require(Shared.Rules.Progression)

describe("RunLevel", function()
	it("la curva de partida sube 50 por nivel desde 100", function()
		expect(RunLevel.XpForNextLevel(1)).toBe(100)
		expect(RunLevel.XpForNextLevel(2)).toBe(150)
		expect(RunLevel.XpForNextLevel(6)).toBe(350)
	end)

	it("una partida nueva empieza en nivel 1 con todo bloqueado y 1 punto", function()
		local state = RunLevel.New()
		expect(state.level).toBe(1)
		expect(state.xp).toBe(0)
		expect(state.abilityRanks).toEqual({ 0, 0, 0 })
		expect(state.bleedLevel).toBe(1)
		expect(Progression.PointsAvailable(state)).toBe(1)
	end)

	it("sumar XP sube los niveles que alcance y guarda el resto", function()
		local state = RunLevel.New()
		expect(RunLevel.AddXp(state, 260)).toBe(2) -- 100 + 150
		expect(state.level).toBe(3)
		expect(state.xp).toBe(10)
		expect(Progression.PointsAvailable(state)).toBe(3)
	end)

	it("en el tope de nivel la XP se descarta", function()
		local state = RunLevel.New()
		state.level = RunLevel.MaxLevel
		expect(RunLevel.AddXp(state, 5000)).toBe(0)
		expect(state.level).toBe(RunLevel.MaxLevel)
		expect(state.xp).toBe(0)
	end)

	it("no pasa del tope aunque la XP alcance para más", function()
		local state = RunLevel.New()
		RunLevel.AddXp(state, 1000000)
		expect(state.level).toBe(RunLevel.MaxLevel)
		expect(state.xp).toBe(0)
	end)

	it("en el nivel 1 se desbloquea una habilidad normal y no se puede subir más", function()
		local state = RunLevel.New()
		expect(Progression.TryUpgradeAbility(state, 1, "HeavyShot")).toBe(true)
		expect(state.abilityRanks[1]).toBe(1)
		state.level = 2 -- hay punto, pero el tope del nivel 2 es rango 1
		expect(Progression.CanUpgradeAbility(state, 1, "HeavyShot")).toBe("LevelTooLow")
	end)

	it("la definitiva se abre en el nivel 6", function()
		local state = RunLevel.New()
		state.level = 5
		expect(Progression.CanUpgradeAbility(state, 3, "Ultimate")).toBe("LevelTooLow")
		state.level = 6
		expect(Progression.TryUpgradeAbility(state, 3, "Ultimate")).toBe(true)
	end)

	it("el nivel permanente da 8 puntos de árbol por nivel", function()
		expect(RunLevel.TreePointsPerCharacterLevel).toBe(8)
	end)
end)
