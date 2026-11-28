-- Traducido de Assets/Tests/EditMode/FrierenTreeTests.cs (Unity), salvo SlowRules_* (SlowRules.spec) y
-- ManaPool_Gain (ManaPool.spec). PierceMultiplier numera a los enemigos desde 1.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local Rules = ReplicatedStorage.Shared.Rules
local SkillTreeRules = require(Rules.SkillTreeRules)
local TreeBonuses = require(Rules.TreeBonuses)
local FrierenTreeMath = require(Rules.FrierenTreeMath)

-- Los bonos de `times` nodos con el mismo efecto.
local function computeOne(kind: string, value: number, times: number?)
	local nodes, ids = {}, {}
	for i = 1, times or 1 do
		local id = "n" .. i
		table.insert(
			nodes,
			{ id = id, cost = 1, isRoot = true, effects = { { type = kind, value = value } } }
		)
		table.insert(ids, id)
	end
	return SkillTreeRules.Compute({ nodes = nodes }, ids)
end

describe("Árbol de la maga: bonos", function()
	it("cada efecto de la maga va a su campo", function()
		local cases = {
			{ "ZoltraakDamagePercent", 0.15, 2, "ZoltraakDamagePercent", 0.3 },
			{ "ZoltraakChargeTime", 0.15, 2, "ZoltraakChargeReduction", 0.3 },
			{ "ZoltraakRadius", 0.5, 2, "ZoltraakRadiusBonus", 1 },
			{ "ZoltraakEcho", 0.5, 1, "ZoltraakEchoFraction", 0.5 },
			{ "ZoltraakFrost", 0.4, 1, "ZoltraakFrostSlow", 0.4 },
			{ "ManaMax", 20, 2, "ManaMaxBonus", 40 },
			{ "ManaRegen", 0.75, 2, "ManaRegenBonus", 1.5 },
			{ "ManaCostPercent", 0.4, 1, "ManaCostReduction", 0.4 },
			{ "ManaOnKill", 3, 1, "ManaOnKill", 3 },
			{ "ManaFocus", 2, 1, "ManaFocusMultiplier", 2 },
			{ "BeamDamagePercent", 0.15, 2, "BeamDamagePercent", 0.3 },
			{ "BeamRadius", 0.2, 1, "BeamRadiusBonus", 0.2 },
			{ "BeamCooldown", 0.5, 2, "BeamCooldownReduction", 1 },
			{ "BeamExtraCharges", 1, 1, "BeamExtraCharges", 1 },
			{ "BeamFrost", 0.6, 1, "BeamFrostSlow", 0.6 },
			{ "BeamPierceDamage", 0.15, 1, "BeamPierceDamage", 0.15 },
			{ "FieldRadius", 1, 1, "FieldRadiusBonus", 1 },
			{ "FieldDuration", 1.5, 1, "FieldDurationBonus", 1.5 },
			{ "FieldCooldown", 3, 1, "FieldCooldownReduction", 3 },
			{ "FieldHeal", 0.01, 4, "FieldHealBonus", 0.04 },
			{ "FieldSlow", 0.1, 4, "FieldSlowBonus", 0.4 },
			{ "FieldPoison", 0.5, 1, "FieldPoison", 0.5 },
			{ "FieldPoisonDamagePercent", 0.5, 1, "FieldPoisonDamagePercent", 0.5 },
			{ "PulseDuration", 1.5, 2, "PulseDurationBonus", 3 },
			{ "PulseStun", 0.5, 1, "PulseStunBonus", 0.5 },
			{ "PulseCooldown", 8, 2, "PulseCooldownReduction", 16 },
			{ "PulseZoltraakRain", 1, 1, "PulseRainInterval", 1 },
			{ "PulseFinalBlast", 3, 1, "PulseFinalBlastMultiplier", 3 },
			{ "PulseMark", 0.3, 1, "PulseMarkBonus", 0.3 },
		}
		for _, case in cases do
			expect(computeOne(case[1], case[2], case[3])[case[4]]).toBeCloseTo(case[5], 4)
		end
		expect(computeOne("ZoltraakOvercharge", 1).ZoltraakOvercharge).toBe(true)
		expect(computeOne("PulseWholeMap", 1).PulseWholeMap).toBe(true)
	end)

	it("sin nodos, los campos de la maga quedan neutros", function()
		local none = TreeBonuses.new()
		expect(none.ZoltraakOvercharge).toBe(false)
		expect(none.PulseWholeMap).toBe(false)
		expect(none.PulseRainInterval).toBe(0)
		expect(none.ManaFocusMultiplier).toBe(0)
	end)
end)

describe("FrierenTreeMath", function()
	it("la carga nunca baja del mínimo", function()
		for _, case in { { 1.2, 0, 1.2 }, { 1.2, 0.3, 0.9 }, { 1.2, 5, 0.3 } } do
			expect(FrierenTreeMath.ChargeSeconds(case[1], case[2])).toBeCloseTo(case[3], 4)
		end
	end)

	it("la ralentización del campo tiene tope de ochenta por ciento", function()
		for _, case in { { 0.4, 0, 0.4 }, { 0.4, 0.4, 0.8 }, { 0.4, 0.6, 0.8 } } do
			expect(FrierenTreeMath.FieldSlow(case[1], case[2])).toBeCloseTo(case[3], 4)
		end
	end)

	it("el costo de maná aplica la reducción", function()
		for _, case in { { 25, 0.4, 15 }, { 20, 0.4, 12 }, { 50, 0.4, 30 }, { 25, 0, 25 } } do
			expect(FrierenTreeMath.ManaCost(case[1], case[2])).toBeCloseTo(case[3], 4)
		end
	end)

	it("la perforación crece por enemigo hasta el tope", function()
		for _, case in { { 1, 1 }, { 2, 1.15 }, { 7, 1.9 }, { 11, 1.9 } } do
			expect(FrierenTreeMath.PierceMultiplier(case[1], 0.15)).toBeCloseTo(case[2], 4)
		end
	end)

	it("cada tick de veneno es la mitad del disparo básico por segundo", function()
		expect(FrierenTreeMath.PoisonTickDamage(8, 0.5, 0)).toBe(2) -- 4 por segundo en ticks de 0,5 s
		expect(FrierenTreeMath.PoisonTickDamage(8, 0.5, 0.5)).toBe(3) -- Veneno II
		expect(FrierenTreeMath.PoisonTickDamage(1, 0.5, 0)).toBe(1) -- nunca menos de 1
		expect(FrierenTreeMath.PoisonTickDamage(8, 0, 0)).toBe(0) -- sin el nodo no envenena
	end)

	it("Concentración duplica la regeneración solo tras tres segundos sin daño", function()
		expect(FrierenTreeMath.RegenMultiplier(0, 10, 0)).toBe(1)
		expect(FrierenTreeMath.RegenMultiplier(2, 10, 8)).toBe(1)
		expect(FrierenTreeMath.RegenMultiplier(2, 10, 7)).toBe(2)
	end)

	it("Scale suma el bono y sin bono deja el daño igual", function()
		expect(FrierenTreeMath.Scale(10, 0.3)).toBe(13)
		expect(FrierenTreeMath.Scale(10, 0)).toBe(10)
	end)
end)
