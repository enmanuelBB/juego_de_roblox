-- Tests nuevos (no vienen de Unity): las oleadas de la versión de Roblox, decisión D61 de notas/DECISIONES.md
-- (zonas con jefes en las rondas 5, 10 y 15, vida exponencial por ronda, tiempo extra, escalado por jugadores y
-- modificadores por modo). Los números son de partida y se ajustan jugando: si cambian, cambiar estos tests a la vez.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local Data = ReplicatedStorage.Shared.Data
local Zones = require(Data.Zones)
local GameModes = require(Data.GameModes)
local GameData = require(Data.GameData)
local EnemyDefinition = require(Data.EnemyDefinition)
local RoundPlanner = require(ReplicatedStorage.Shared.Rules.RoundPlanner)

-- Los tests ya saben que la zona o el modo existen: se quita el "puede ser nil" del tipo.
local function zoneOf(id: string): any
	return Zones.Get(id)
end

local function modeOf(id: string): any
	return GameModes.Get(id)
end

local function context(
	mode: string,
	zone: string?,
	players: number?,
	modifiers: { any }?
): RoundPlanner.Context
	return { Mode = mode, Zone = zone or "zona_vampiro", Players = players or 1, Modifiers = modifiers or {} }
end

local function total(plan: RoundPlanner.RoundPlan): number
	local sum = 0
	for _, group in plan.Groups do
		sum += group.Count
	end
	return sum
end

describe("Zonas", function()
	it("hay tres zonas, en orden", function()
		expect(#Zones.Order).toBe(3)
		for _, id in Zones.Order do
			expect(zoneOf(id)).never.toBe(nil)
		end
	end)

	it("cada zona tiene jefes en las rondas 5, 10 y 15, y el de la 15 es de nivel jefe", function()
		for _, id in Zones.Order do
			local zone = zoneOf(id)
			for _, round in { 5, 10, 15 } do
				local boss = GameData.Enemy(zone.bosses[round])
				expect(boss).never.toBe(nil)
				expect(EnemyDefinition.IsBoss(boss)).toBe(true)
			end
			expect(GameData.Enemy(zone.bosses[15]).tier).toBe("Boss")
		end
	end)

	it("cada zona es más difícil que la anterior", function()
		for i = 2, #Zones.Order do
			local previous = zoneOf(Zones.Order[i - 1])
			local current = zoneOf(Zones.Order[i])
			expect(current.healthMultiplier > previous.healthMultiplier).toBe(true)
		end
	end)

	it(
		"la primera zona está abierta y cada una se abre al vencer al jefe principal de la anterior",
		function()
			local first, second, third = Zones.Order[1], Zones.Order[2], Zones.Order[3]
			expect(Zones.IsUnlocked(first, {})).toBe(true)
			expect(Zones.IsUnlocked(second, {})).toBe(false)
			expect(Zones.IsUnlocked(second, { [first] = true })).toBe(true)
			expect(Zones.IsUnlocked(third, { [first] = true })).toBe(false)
			expect(Zones.IsUnlocked(third, { [first] = true, [second] = true })).toBe(true)
		end
	)

	it("en un grupo, todos tienen que tener la zona abierta", function()
		local first, second = Zones.Order[1], Zones.Order[2]
		local veteran = { [first] = true }
		local newcomer = {}
		expect(Zones.CanGroupPlay(first, { veteran, newcomer })).toBe(true)
		expect(Zones.CanGroupPlay(second, { veteran, veteran })).toBe(true)
		expect(Zones.CanGroupPlay(second, { veteran, newcomer })).toBe(false)
	end)
end)

describe("Modos de juego", function()
	it("existen los cinco modos", function()
		for _, id in { "Normal", "Endless", "Weekly", "Expedition", "Daily" } do
			expect(modeOf(id)).never.toBe(nil)
		end
	end)

	it(
		"quién elige la zona: el jugador en normal, endless y expedición; al azar en semanal y diario",
		function()
			expect(modeOf("Normal").zoneChoice).toBe("Player")
			expect(modeOf("Endless").zoneChoice).toBe("Player")
			expect(modeOf("Expedition").zoneChoice).toBe("Player")
			expect(modeOf("Weekly").zoneChoice).toBe("Random")
			expect(modeOf("Daily").zoneChoice).toBe("Random")
		end
	)

	it("el semanal y la expedición dan una mejora de tres por ronda", function()
		expect(modeOf("Weekly").upgradesEachRound).toBe(true)
		expect(modeOf("Expedition").upgradesEachRound).toBe(true)
		expect(modeOf("Normal").upgradesEachRound).toBe(false)
	end)
end)

describe("RoundPlanner: vida por ronda", function()
	it("normal: crece un 18% por ronda, de forma exponencial", function()
		expect(RoundPlanner.HealthScale(context("Normal"), 1)).toBeCloseTo(1, 4)
		expect(RoundPlanner.HealthScale(context("Normal"), 2)).toBeCloseTo(1.18, 4)
		expect(RoundPlanner.HealthScale(context("Normal"), 5)).toBeCloseTo(1.18 ^ 4, 4)
		expect(RoundPlanner.HealthScale(context("Normal"), 15)).toBeCloseTo(10.147, 2)
	end)

	it("endless: crece un 10% por ronda", function()
		expect(RoundPlanner.HealthScale(context("Endless"), 15)).toBeCloseTo(1.1 ^ 14, 4)
		expect(RoundPlanner.HealthScale(context("Endless"), 50)).toBeCloseTo(1.1 ^ 49, 2)
	end)

	it("la zona multiplica la vida", function()
		local first = RoundPlanner.HealthScale(context("Normal", Zones.Order[1]), 5)
		local third = RoundPlanner.HealthScale(context("Normal", Zones.Order[3]), 5)
		expect(third / first).toBeCloseTo(zoneOf(Zones.Order[3]).healthMultiplier, 4)
	end)

	it("cada jugador extra suma la mitad de vida", function()
		local solo = RoundPlanner.HealthScale(context("Normal", nil, 1), 3)
		expect(RoundPlanner.HealthScale(context("Normal", nil, 2), 3) / solo).toBeCloseTo(1.5, 4)
		expect(RoundPlanner.HealthScale(context("Normal", nil, 4), 3) / solo).toBeCloseTo(2.5, 4)
	end)

	it("los modificadores del modo se aplican y se multiplican entre sí", function()
		local base = RoundPlanner.HealthScale(context("Daily"), 3)
		local harder = RoundPlanner.HealthScale(context("Daily", nil, 1, { { enemyHealth = 1.5 } }), 3)
		local both = RoundPlanner.HealthScale(
			context("Daily", nil, 1, { { enemyHealth = 1.5 }, { enemyHealth = 2 } }),
			3
		)
		expect(harder / base).toBeCloseTo(1.5, 4)
		expect(both / base).toBeCloseTo(3, 4)
	end)
end)

describe("RoundPlanner: modificadores", function()
	it("sin modificadores, todo vale 1", function()
		local combined = RoundPlanner.CombineModifiers({})
		for _, key in { "enemyHealth", "enemyDamage", "playerDamage", "goldPerKill", "enemySpeed" } do
			expect(combined[key]).toBe(1)
		end
	end)

	it("las condiciones del diario de ejemplo", function()
		-- Enemigos con +50% de vida, −50% de daño del jugador, menos oro por enemigo.
		local combined = RoundPlanner.CombineModifiers({
			{ enemyHealth = 1.5 },
			{ playerDamage = 0.5 },
			{ goldPerKill = 0.5 },
		})
		expect(combined.enemyHealth).toBeCloseTo(1.5, 4)
		expect(combined.playerDamage).toBeCloseTo(0.5, 4)
		expect(combined.goldPerKill).toBeCloseTo(0.5, 4)
		expect(combined.enemyDamage).toBe(1)
	end)
end)

describe("RoundPlanner: tiempo extra", function()
	it("la vida sube un 25% cada 15 segundos", function()
		expect(RoundPlanner.OvertimeMultiplier(0)).toBeCloseTo(1, 4)
		expect(RoundPlanner.OvertimeMultiplier(15)).toBeCloseTo(1.25, 4)
		expect(RoundPlanner.OvertimeMultiplier(30)).toBeCloseTo(1.5625, 4)
		expect(RoundPlanner.OvertimeMultiplier(120)).toBeCloseTo(1.25 ^ 8, 3) -- a los 2 minutos, ×6
	end)

	it("crece de forma pareja, sin saltos", function()
		expect(RoundPlanner.OvertimeMultiplier(7.5)).toBeCloseTo(math.sqrt(1.25), 4)
	end)

	it("solo el normal y la expedición tienen tiempo extra", function()
		expect(RoundPlanner.HasOvertime(context("Normal"))).toBe(true)
		expect(RoundPlanner.HasOvertime(context("Expedition"))).toBe(true)
		expect(RoundPlanner.HasOvertime(context("Weekly"))).toBe(false)
		expect(RoundPlanner.HasOvertime(context("Endless"))).toBe(false)
		expect(RoundPlanner.HasOvertime(context("Daily"))).toBe(false)
	end)
end)

describe("RoundPlanner: jefes y final", function()
	it("los jefes de la zona salen en las rondas 5, 10 y 15", function()
		local zone = zoneOf("zona_vampiro")
		local ctx = context("Normal", "zona_vampiro")
		expect(RoundPlanner.BossFor(ctx, 5)).toBe(zone.bosses[5])
		expect(RoundPlanner.BossFor(ctx, 10)).toBe(zone.bosses[10])
		expect(RoundPlanner.BossFor(ctx, 15)).toBe(zone.bosses[15])
		expect(RoundPlanner.BossFor(ctx, 4)).toBe(nil)
		expect(RoundPlanner.BossFor(ctx, 11)).toBe(nil)
	end)

	it("el de la ronda 15 es el jefe principal", function()
		local ctx = context("Normal")
		expect(RoundPlanner.Build(ctx, 15).IsMainBoss).toBe(true)
		expect(RoundPlanner.Build(ctx, 10).IsMainBoss).toBe(false)
	end)

	it("normal, semanal y expedición terminan en la ronda 15; el diario en la 5 (el primer jefe)", function()
		for _, mode in { "Normal", "Weekly", "Expedition" } do
			expect(RoundPlanner.IsFinalRound(context(mode), 15)).toBe(true)
			expect(RoundPlanner.IsFinalRound(context(mode), 14)).toBe(false)
		end
		expect(RoundPlanner.IsFinalRound(context("Daily"), 5)).toBe(true)
		expect(RoundPlanner.IsFinalRound(context("Daily"), 4)).toBe(false)
	end)

	it("pasado el final no hay más rondas ni jefes", function()
		expect(RoundPlanner.BossFor(context("Normal"), 20)).toBe(nil)
		expect(RoundPlanner.BossFor(context("Daily"), 10)).toBe(nil)
	end)

	it("el endless no termina y repite los jefes cada 15 rondas", function()
		local zone = zoneOf("zona_vampiro")
		local ctx = context("Endless", "zona_vampiro")
		expect(RoundPlanner.IsFinalRound(ctx, 15)).toBe(false)
		expect(RoundPlanner.IsFinalRound(ctx, 500)).toBe(false)
		expect(RoundPlanner.BossFor(ctx, 20)).toBe(zone.bosses[5])
		expect(RoundPlanner.BossFor(ctx, 25)).toBe(zone.bosses[10])
		expect(RoundPlanner.BossFor(ctx, 30)).toBe(zone.bosses[15])
		expect(RoundPlanner.BossFor(ctx, 31)).toBe(nil)
	end)
end)

describe("RoundPlanner: cantidad de enemigos", function()
	it("la ronda usa los enemigos del set de oleadas de la zona", function()
		local plan = RoundPlanner.Build(context("Normal"), 1)
		local fromWaves = GameData.WaveSet(zoneOf("zona_vampiro").waveSet).waves[1]
		local expected = 0
		for _, group in fromWaves.enemyGroups do
			expected += group.count
		end
		expect(total(plan)).toBe(expected)
	end)

	it("cada jugador extra suma un 25% de enemigos", function()
		local solo = total(RoundPlanner.Build(context("Normal", nil, 1), 1))
		local duo = total(RoundPlanner.Build(context("Normal", nil, 2), 1))
		expect(math.abs(duo - solo * 1.25) <= #RoundPlanner.Build(context("Normal"), 1).Groups).toBe(true)
	end)

	it("la cantidad de enemigos de una ronda tiene tope", function()
		local plan = RoundPlanner.Build(context("Endless", nil, 4), 200)
		expect(total(plan)).toBe(GameModes.MaxEnemiesPerRound)
		for _, group in plan.Groups do
			expect(group.Count >= 0).toBe(true)
		end
	end)

	it("el plan trae la vida, los modificadores y si es la última ronda", function()
		local plan = RoundPlanner.Build(context("Daily", nil, 1, { { playerDamage = 0.5 } }), 5)
		expect(plan.HealthScale).toBeCloseTo(RoundPlanner.HealthScale(context("Daily"), 5), 4)
		expect(plan.Modifiers.playerDamage).toBeCloseTo(0.5, 4)
		expect(plan.IsFinalRound).toBe(true)
		expect(plan.Boss).toBe(zoneOf("zona_vampiro").bosses[5])
	end)
end)
