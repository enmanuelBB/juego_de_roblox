-- Traducido de WaveBuilderTests.cs, de los tests de Interleave/CountRemaining de WavePackTests.cs y de los tests de
-- oleadas de jefe de BossRulesTests.cs (Unity). En Luau los enemigos de una oleada son ids (texto), como en los datos
-- convertidos; aquí se usan ids de prueba ("normal", "tank", "flyer").
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect, beforeEach =
	JestGlobals.describe, JestGlobals.it, JestGlobals.expect, JestGlobals.beforeEach

local GameData = require(ReplicatedStorage.Shared.Data.GameData)
local WaveBuilder = require(ReplicatedStorage.Shared.Rules.WaveBuilder)

local function wave(name: string, interval: number, groups: { { any } })
	local enemyGroups = {}
	for _, group in groups do
		table.insert(enemyGroups, GameData.New("EnemyGroup", { enemy = group[1], count = group[2] }))
	end
	return GameData.New("Wave", { waveName = name, spawnInterval = interval, enemyGroups = enemyGroups })
end

local function groups(list: { { any } })
	local result = {}
	for _, group in list do
		table.insert(result, { Enemy = group[1], Count = group[2] })
	end
	return result
end

describe("WaveBuilder.Build", function()
	local set

	beforeEach(function()
		-- Mismas oleadas que la escena original.
		set = GameData.New("WaveSet", {
			healthMultiplierPerWave = 0.15,
			extraEnemiesPerWave = 2,
			infiniteSpawnInterval = 1,
			waves = {
				wave("Oleada 1", 2, { { "normal", 10 } }),
				wave("Oleada 2", 1.5, { { "normal", 20 } }),
				wave("Oleada 3", 1.5, { { "normal", 15 }, { "tank", 5 } }),
			},
		})
	end)

	it("una oleada definida usa sus grupos y su intervalo", function()
		local plan = WaveBuilder.Build(set, 3)
		expect(#plan.Groups).toBe(2)
		expect(plan.Groups[1].Enemy).toBe("normal")
		expect(plan.Groups[1].Count).toBe(15)
		expect(plan.Groups[2].Enemy).toBe("tank")
		expect(plan.Groups[2].Count).toBe(5)
		expect(plan.SpawnInterval).toBeCloseTo(1.5, 4)
		expect(plan.HealthScale).toBeCloseTo(1, 4)
	end)

	it("la primera oleada extra suma enemigos y vida a la última", function()
		local plan = WaveBuilder.Build(set, 4)
		expect(plan.Groups[1].Count).toBe(17)
		expect(plan.Groups[2].Count).toBe(7)
		expect(plan.SpawnInterval).toBeCloseTo(1, 4)
		expect(plan.HealthScale).toBeCloseTo(1.15, 4)
	end)

	it("las oleadas extra siguientes crecen de forma lineal", function()
		local plan = WaveBuilder.Build(set, 6) -- 3 por encima de la última definida
		expect(plan.Groups[1].Count).toBe(21)
		expect(plan.Groups[2].Count).toBe(11)
		expect(plan.HealthScale).toBeCloseTo(1.45, 4)
	end)

	it("no modifica el asset", function()
		WaveBuilder.Build(set, 6)
		expect(set.waves[3].enemyGroups[1].count).toBe(15)
	end)

	it("sin set o sin oleadas devuelve un plan vacío", function()
		expect(#WaveBuilder.Build(nil, 1).Groups).toBe(0)
		set.waves = {}
		expect(#WaveBuilder.Build(set, 1).Groups).toBe(0)
	end)
end)

describe("WaveBuilder.Merge", function()
	it("el mismo enemigo suma las cantidades", function()
		local merged = WaveBuilder.Merge(groups({ { "normal", 10 } }), groups({ { "normal", 4 } }))
		expect(#merged).toBe(1)
		expect(merged[1].Count).toBe(14)
	end)

	it("un enemigo nuevo se agrega al final", function()
		local merged = WaveBuilder.Merge(groups({ { "normal", 10 } }), groups({ { "tank", 3 } }))
		expect(#merged).toBe(2)
		expect(merged[2].Enemy).toBe("tank")
	end)

	it("no modifica las listas que recibe", function()
		local baseGroups = groups({ { "normal", 10 } })
		local extra = groups({ { "normal", 4 } })
		WaveBuilder.Merge(baseGroups, extra)
		expect(baseGroups[1].Count).toBe(10)
		expect(extra[1].Count).toBe(4)
	end)
end)

-- De WavePackTests.cs
describe("WaveBuilder: orden de aparición", function()
	it("Interleave mezcla los tipos", function()
		local order = WaveBuilder.Interleave(groups({ { "normal", 3 }, { "flyer", 2 }, { "tank", 1 } }))
		expect(order).toEqual({ "normal", "flyer", "tank", "normal", "flyer", "normal" })
	end)

	it("Interleave conserva a todos y salta los grupos vacíos", function()
		local order = WaveBuilder.Interleave({
			{ Enemy = "normal", Count = 0 },
			{ Enemy = "flyer", Count = 4 },
			{ Count = 2 },
		})
		expect(order).toEqual({ "flyer", "flyer", "flyer", "flyer" })
	end)

	it("CountRemaining agrupa lo que todavía no apareció", function()
		local remaining = WaveBuilder.CountRemaining({ "normal", "flyer", "normal", "flyer", "normal" }, 3)
		expect(#remaining).toBe(2)
		expect(remaining[1].Enemy).toBe("normal")
		expect(remaining[1].Count).toBe(2)
		expect(remaining[2].Enemy).toBe("flyer")
		expect(remaining[2].Count).toBe(1)
	end)

	it("CountRemaining queda vacío cuando ya aparecieron todos", function()
		local order = { "normal", "flyer" }
		expect(#WaveBuilder.CountRemaining(order, 3)).toBe(0)
		expect(#WaveBuilder.CountRemaining(order, 8)).toBe(0)
	end)
end)

-- De BossRulesTests.cs
describe("WaveBuilder: jefes", function()
	local function setWithBosses()
		return GameData.New("WaveSet", {
			waves = { GameData.New("Wave", { enemyGroups = {}, spawnInterval = 1 }) },
			bossCycleLength = 20,
			bosses = {
				GameData.New("BossWave", { wave = 5, boss = "charger" }),
				GameData.New("BossWave", { wave = 10, boss = "summoner" }),
			},
		})
	end

	it("BossFor devuelve el jefe de esa oleada y de ninguna otra", function()
		local set = setWithBosses()
		expect(WaveBuilder.BossFor(set, 5)).toBe("charger")
		expect(WaveBuilder.BossFor(set, 10)).toBe("summoner")
		expect(WaveBuilder.BossFor(set, 6)).toBe(nil)
		expect(WaveBuilder.BossFor(set, 1)).toBe(nil)
	end)

	it("el ciclo de jefes se repite pasada su longitud", function()
		local set = setWithBosses()
		expect(WaveBuilder.BossFor(set, 25)).toBe("charger")
		expect(WaveBuilder.BossFor(set, 30)).toBe("summoner")
		expect(WaveBuilder.BossFor(set, 45)).toBe("charger")
		expect(WaveBuilder.BossFor(set, 26)).toBe(nil)
	end)

	it("sin ciclo no se repite", function()
		local set = setWithBosses()
		set.bossCycleLength = 0
		expect(WaveBuilder.BossFor(set, 5)).toBe("charger")
		expect(WaveBuilder.BossFor(set, 25)).toBe(nil)
	end)

	it("sin jefes o sin set no hay jefe", function()
		expect(WaveBuilder.BossFor(nil, 5)).toBe(nil)
		expect(WaveBuilder.BossFor(GameData.New("WaveSet"), 5)).toBe(nil)
	end)

	it("salta las entradas sin jefe", function()
		local set = setWithBosses()
		set.bosses = { GameData.New("BossWave", { wave = 5 }) }
		expect(WaveBuilder.BossFor(set, 5)).toBe(nil)
	end)

	it("Build pone al jefe en el plan de su oleada", function()
		local set = setWithBosses()
		expect(WaveBuilder.Build(set, 5).Boss).toBe("charger") -- oleada 5
		expect(WaveBuilder.Build(set, 4).Boss).toBe(nil)
	end)
end)
