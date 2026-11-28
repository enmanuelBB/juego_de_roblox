-- Traducido de Assets/Tests/EditMode/SkillTreeTests.cs (Unity). Los 4 tests del guardado (Parse_V3, JSON, Validate,
-- CurrentVersion) van con el bloque 6 (guardado).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect, beforeEach =
	JestGlobals.describe, JestGlobals.it, JestGlobals.expect, JestGlobals.beforeEach

local Rules = ReplicatedStorage.Shared.Rules
local SkillTreeRules = require(Rules.SkillTreeRules)
local TreeBonuses = require(Rules.TreeBonuses)

local function node(id: string, cost: number, root: boolean, effect: { any }, ...: string)
	return {
		id = id,
		displayName = id,
		cost = cost,
		isRoot = root,
		connections = { ... },
		effects = { { type = effect[1], value = effect[2] } },
	}
end

local function character(points: number, ...: string)
	return { id = "test", skillPoints = points, skillNodes = { ... } }
end

-- Un árbol con un nodo raíz suelto por cada efecto; devuelve el árbol y la lista de ids (todos comprados).
local function oneNodePerEffect(effects: { { any } })
	local nodes, ids = {}, {}
	for i, e in effects do
		local id = "n" .. i
		table.insert(nodes, node(id, 1, true, e))
		table.insert(ids, id)
	end
	return { nodes = nodes }, ids
end

-- Grafo de prueba:   core(raíz) - a - b        c (isla: sin conexión a nadie)
local tree
beforeEach(function()
	tree = {
		nodes = {
			node("core", 1, true, { "DamagePercent", 0.02 }, "a"),
			node("a", 2, false, { "MaxHealth", 5 }, "core", "b"),
			node("b", 3, false, { "MaxHealth", 5 }, "a", "fantasma"),
			node("c", 1, false, { "MoveSpeedPercent", 0.03 }),
		},
	}
end)

describe("SkillTreeRules: puntos por oleada", function()
	it("crecen cada cinco oleadas", function()
		for _, case in { { 1, 1 }, { 4, 1 }, { 5, 2 }, { 9, 2 }, { 10, 3 }, { 14, 3 }, { 15, 4 } } do
			expect(SkillTreeRules.PointsForWave(case[1])).toBe(case[2])
		end
	end)

	it("nunca bajan de uno", function()
		expect(SkillTreeRules.PointsForWave(0)).toBe(1)
		expect(SkillTreeRules.PointsForWave(-3)).toBe(1)
	end)
end)

describe("SkillTreeRules: desbloqueo", function()
	it("la raíz siempre está desbloqueada", function()
		expect(SkillTreeRules.IsUnlocked(tree, SkillTreeRules.Find(tree, "core"), {})).toBe(true)
	end)

	it("necesita un vecino comprado", function()
		expect(SkillTreeRules.IsUnlocked(tree, SkillTreeRules.Find(tree, "a"), {})).toBe(false)
		expect(SkillTreeRules.IsUnlocked(tree, SkillTreeRules.Find(tree, "a"), { "core" })).toBe(true)
	end)

	it("un vecino que no existe no desbloquea ni rompe", function()
		-- "b" lista a "fantasma", que no existe; aunque el guardado lo tenga, no abre nada.
		expect(SkillTreeRules.IsUnlocked(tree, SkillTreeRules.Find(tree, "b"), { "fantasma" })).toBe(false)
	end)

	it("un nodo sin conexiones que no es raíz queda bloqueado", function()
		expect(SkillTreeRules.IsUnlocked(tree, SkillTreeRules.Find(tree, "c"), { "core", "a", "b" })).toBe(
			false
		)
	end)
end)

describe("SkillTreeRules: comprar", function()
	it("CanBuy dice cada motivo", function()
		expect(SkillTreeRules.CanBuy(tree, character(9), "nope")).toBe("UnknownNode")
		expect(SkillTreeRules.CanBuy(tree, character(9, "core"), "core")).toBe("Owned")
		expect(SkillTreeRules.CanBuy(tree, character(9), "a")).toBe("Locked")
		expect(SkillTreeRules.CanBuy(tree, character(0), "core")).toBe("NoPoints")
		expect(SkillTreeRules.CanBuy(tree, character(1), "core")).toBe("None")
	end)

	it("TryBuy gasta los puntos y anota el nodo", function()
		local save = character(3)
		expect(SkillTreeRules.TryBuy(tree, save, "core")).toBe(true)
		expect(save.skillPoints).toBe(2)
		expect(save.skillNodes).toEqual({ "core" })
	end)

	it("TryBuy bloqueado no cambia nada", function()
		local save = character(1)
		expect(SkillTreeRules.TryBuy(tree, save, "a")).toBe(false) -- bloqueado
		expect(save.skillPoints).toBe(1)
		expect(#save.skillNodes).toBe(0)
	end)

	it("no se puede comprar el mismo nodo dos veces", function()
		local save = character(5)
		SkillTreeRules.TryBuy(tree, save, "core")
		expect(SkillTreeRules.TryBuy(tree, save, "core")).toBe(false)
		expect(save.skillPoints).toBe(4)
	end)
end)

describe("SkillTreeRules: reinicio", function()
	it("devuelve todo lo gastado y vacía la lista", function()
		local save = character(0, "core", "a")
		expect(SkillTreeRules.Reset(tree, save)).toBe(3) -- 1 + 2
		expect(save.skillPoints).toBe(3)
		expect(#save.skillNodes).toBe(0)
	end)

	it("sin nada comprado devuelve cero sin fallar", function()
		local save = character(0)
		expect(SkillTreeRules.Reset(tree, save)).toBe(0)
		expect(save.skillPoints).toBe(0)
	end)

	it("un nodo que ya no existe se descarta sin reembolso", function()
		local save = character(0, "core", "borrado")
		expect(SkillTreeRules.Reset(tree, save)).toBe(1)
		expect(#save.skillNodes).toBe(0)
	end)
end)

describe("SkillTreeRules: bonos", function()
	it("suma los efectos de los nodos comprados", function()
		local bonuses = SkillTreeRules.Compute(tree, { "core", "a", "b" })
		expect(bonuses.MaxHealthBonus).toBe(10)
		expect(TreeBonuses.DamageMultiplier(bonuses)).toBeCloseTo(1.02, 4)
		expect(TreeBonuses.SpeedMultiplier(bonuses)).toBeCloseTo(1, 4)
	end)

	it("ignora los ids que ya no existen", function()
		local bonuses = SkillTreeRules.Compute(tree, { "core", "borrado" })
		expect(TreeBonuses.DamageMultiplier(bonuses)).toBeCloseTo(1.02, 4)
		expect(bonuses.MaxHealthBonus).toBe(0)
	end)

	it("sin árbol o sin nodos es neutro", function()
		local none = SkillTreeRules.Compute(nil, { "core" })
		local empty = SkillTreeRules.Compute(tree, {})
		expect(TreeBonuses.DamageMultiplier(none)).toBe(1)
		expect(none.HeavyShotExtraCharges).toBe(0)
		expect(TreeBonuses.SpeedMultiplier(empty)).toBe(1)
	end)

	-- Cada caso: { tipo de efecto, valor, campo de los bonos, valor esperado }.
	local function expectEachEffect(cases: { { any } })
		local effects = {}
		for _, case in cases do
			table.insert(effects, { case[1], case[2] })
		end
		local all, ids = oneNodePerEffect(effects)
		local b = SkillTreeRules.Compute(all, ids)
		for _, case in cases do
			expect(b[case[3]]).toBeCloseTo(case[4], 4)
		end
	end

	it("cada efecto de habilidad va a su campo", function()
		expectEachEffect({
			{ "HeavyShotExtraBullets", 1, "HeavyShotExtraBullets", 1 },
			{ "HeavyShotExtraCharges", 2, "HeavyShotExtraCharges", 2 },
			{ "HeavyShotCooldown", 1.5, "HeavyShotCooldownReduction", 1.5 },
			{ "MistBleedOnPass", 2, "MistBleedOnPass", 2 },
			{ "MistSlow", 0.3, "MistSlow", 0.3 },
			{ "MistDuration", 1, "MistDurationBonus", 1 },
			{ "MistCooldown", 2, "MistCooldownReduction", 2 },
			{ "UltDuration", 1.5, "UltDurationBonus", 1.5 },
			{ "UltCooldown", 8, "UltCooldownReduction", 8 },
			{ "UltLifeSteal", 0.15, "UltLifeStealBonus", 0.15 },
		})
	end)

	it("cada efecto del espadachín va a su campo", function()
		expectEachEffect({
			{ "StunChance", 0.03, "StunChanceBonus", 0.03 },
			{ "StunnedDamagePercent", 0.15, "StunnedDamagePercent", 0.15 },
			{ "FuryGainPercent", 0.25, "FuryGainPercent", 0.25 },
			{ "SoulHealBonus", 0.01, "SoulHealBonus", 0.01 },
			{ "FlameBurnSeconds", 2, "FlameBurnSecondsBonus", 2 },
			{ "FlameCone", 30, "FlameConeBonus", 30 },
			{ "FlameBurnDamagePercent", 0.5, "FlameBurnDamagePercent", 0.5 },
			{ "FlameRange", 2, "FlameRangeBonus", 2 },
			{ "DashExtraCharges", 1, "DashExtraCharges", 1 },
			{ "DashExtraShots", 1, "DashExtraShots", 1 },
			{ "DashDistance", 1.5, "DashDistanceBonus", 1.5 },
			{ "DashCooldown", 1, "DashCooldownReduction", 1 },
			{ "BerserkDamage", 0.1, "BerserkDamageBonus", 0.1 },
			{ "BerserkDamageTaken", 0.1, "BerserkDamageTakenReduction", 0.1 },
			{ "RoarStun", 1, "RoarStunBonus", 1 },
			{ "RoarRadius", 1.5, "RoarRadiusBonus", 1.5 },
		})
	end)

	it("cada efecto nuevo del espadachín va a su campo", function()
		expectEachEffect({
			{ "SwordArc", 20, "SwordArcBonus", 20 },
			{ "SwordRange", 0.5, "SwordRangeBonus", 0.5 },
			{ "SwordWhirl", 4, "SwordWhirlEvery", 4 },
			{ "SwordHeavy", 0.5, "SwordHeavyBonus", 0.5 },
			{ "SwordMomentum", 0.05, "SwordMomentumPerEnemy", 0.05 },
			{ "StunSpread", 2, "StunSpreadRadius", 2 },
			{ "StunExecute", 0.25, "StunExecuteThreshold", 0.25 },
			{ "StunDuration", 1, "StunDurationBonus", 1 },
			{ "FuryEmpower", 3, "FuryEmpowerMultiplier", 3 },
			{ "FuryUnleashed", 1.5, "FuryUnleashedRange", 1.5 },
			{ "FuryEcho", 30, "FuryEchoRefill", 30 },
			{ "SoulPickupRadius", 1, "SoulPickupRadiusBonus", 1 },
			{ "SoulLifetime", 5, "SoulLifetimeBonus", 5 },
			{ "SoulFury", 10, "SoulFury", 10 },
			{ "SoulBurst", 1, "SoulBurstMultiplier", 1 },
			{ "SoulMagnet", 6, "SoulMagnetRadius", 6 },
			{ "FlameGround", 3, "FlameGroundSeconds", 3 },
			{ "FlameSpread", 3, "FlameSpreadRadius", 3 },
			{ "FlameExtraCharges", 1, "FlameExtraCharges", 1 },
			{ "DashShotDamagePercent", 0.2, "DashShotDamagePercent", 0.2 },
			{ "DashExplosive", 0.6, "DashExplosiveFraction", 0.6 },
			{ "DashHunter", 0.25, "DashHunterFraction", 0.25 },
			{ "DashPierce", 0.2, "DashPierceStep", 0.2 },
			{ "BerserkLowLife", 0.5, "BerserkLowLifeBonus", 0.5 },
			{ "BerserkSoulHeal", 2, "BerserkSoulHealMultiplier", 2 },
			{ "BerserkFinalRoar", 3, "BerserkFinalRoarMultiplier", 3 },
			{ "LastStand", 0.25, "LastStandReduction", 0.25 },
		})
	end)

	it("las mejoras nuevas del espadachín suman, y las opciones de grupo se quedan con la mayor", function()
		local all = {
			nodes = {
				node("a1", 1, true, { "SwordArc", 20 }),
				node("a2", 1, true, { "SwordArc", 20 }),
				node("f1", 1, true, { "FuryEmpower", 3 }),
				node("f2", 1, true, { "FuryEmpower", 2 }),
			},
		}
		local b = SkillTreeRules.Compute(all, { "a1", "a2", "f1", "f2" })
		expect(b.SwordArcBonus).toBeCloseTo(40, 4)
		expect(b.FuryEmpowerMultiplier).toBeCloseTo(3, 4)
	end)

	it("ScaleVsStunned sube el daño solo contra aturdidos", function()
		local b = TreeBonuses.new()
		b.StunnedDamagePercent = 0.15
		expect(TreeBonuses.ScaleVsStunned(b, 100, true)).toBe(115)
		expect(TreeBonuses.ScaleVsStunned(b, 100, false)).toBe(100)
		expect(TreeBonuses.ScaleVsStunned(TreeBonuses.new(), 100, true)).toBe(100) -- sin bono no cambia nada
	end)
end)
