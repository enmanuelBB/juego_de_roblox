-- Traducido de Assets/Tests/EditMode/RunStatsTests.cs (Unity).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local RunStats = require(ReplicatedStorage.Shared.Rules.RunStats)
local Format = RunStats.Format

local function started(level: number?, now: number?)
	local stats = RunStats.new()
	stats:Begin(level or 3, now or 10)
	return stats
end

describe("RunStats", function()
	it("Begin fija el nivel inicial y borra todo", function()
		local stats = started(3)
		stats:EnemyKilled()
		stats:MoneyEarned(50)
		stats:WaveStarted(4)
		stats:Begin(5, 100)
		expect(stats.StartLevel).toBe(5)
		expect(stats.EnemiesKilled).toBe(0)
		expect(stats.MoneyGained).toBe(0)
		expect(stats.WaveReached).toBe(0)
	end)

	it("WaveStarted se queda con la oleada más alta", function()
		local stats = started()
		stats:WaveStarted(1)
		stats:WaveStarted(5)
		stats:WaveStarted(3)
		expect(stats.WaveReached).toBe(5)
	end)

	it("los contadores se acumulan", function()
		local stats = started()
		stats:EnemyKilled()
		stats:EnemyKilled()
		stats:EnemyKilled()
		stats:MoneyEarned(10)
		stats:MoneyEarned(25)
		stats:XpEarned(40)
		stats:XpEarned(5)
		stats:SkillPointsEarned(2)
		stats:SkillPointsEarned(3)
		expect(stats.EnemiesKilled).toBe(3)
		expect(stats.MoneyGained).toBe(35)
		expect(stats.XpGained).toBe(45)
		expect(stats.SkillPointsGained).toBe(5)
	end)

	it("los contadores ignoran cero y negativos", function()
		local stats = started()
		stats:MoneyEarned(-20)
		stats:MoneyEarned(0)
		stats:XpEarned(-1)
		stats:SkillPointsEarned(-3)
		expect(stats.MoneyGained).toBe(0)
		expect(stats.XpGained).toBe(0)
		expect(stats.SkillPointsGained).toBe(0)
	end)

	it("Finish anota el nivel final, los puntos y el tiempo aguantado", function()
		local stats = started(3, 10)
		stats:Finish(6, 4, 95.5)
		expect(stats.EndLevel).toBe(6)
		expect(stats.PointsAvailable).toBe(4)
		expect(stats.SecondsSurvived).toBeCloseTo(85.5, 4)
		expect(stats:LevelsGained()).toBe(3)
	end)

	it("los niveles ganados nunca son negativos", function()
		local stats = started(10)
		stats:Finish(1, 1, 20)
		expect(stats:LevelsGained()).toBe(0)
	end)

	it("Finish sin Begin no da tiempo negativo", function()
		local stats = RunStats.new()
		stats:Finish(2, 0, 50)
		expect(stats.SecondsSurvived >= 0).toBe(true)
	end)

	it("Finish con un momento anterior al inicio deja el tiempo en cero", function()
		local stats = started(nil, 100)
		stats:Finish(1, 0, 40)
		expect(stats.SecondsSurvived).toBe(0)
	end)
end)

describe("RunStats.Format", function()
	it("la duración es minutos y segundos", function()
		local cases = {
			{ 0, "0:00" },
			{ 5, "0:05" },
			{ 59.9, "0:59" },
			{ 75, "1:15" },
			{ 600, "10:00" },
			{ 3725, "62:05" },
			{ -8, "0:00" },
		}
		for _, case in cases do
			expect(Format.Duration(case[1])).toBe(case[2])
		end
	end)

	it("el nivel muestra el salto cuando se subió", function()
		expect(Format.Level("Alucard", 4, 6)).toBe("Alucard: sube del nivel 4 al 6")
	end)

	it("el nivel muestra solo el nivel cuando no se subió", function()
		expect(Format.Level("Alucard", 4, 4)).toBe("Alucard: nivel 4")
		expect(Format.Level("Alucard", 4, 2)).toBe("Alucard: nivel 4")
	end)

	it("los puntos usan singular solo con uno", function()
		for _, case in { { 1, "1 punto" }, { 0, "0 puntos" }, { 7, "7 puntos" } } do
			expect(Format.Points(case[1])).toBe(case[2])
		end
	end)
end)
