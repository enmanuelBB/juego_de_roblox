-- Traducido de Assets/Tests/EditMode/AlucardTreeTests.cs (Unity), salvo los dos de sangrado (BleedStacks.spec).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local Rules = ReplicatedStorage.Shared.Rules
local SkillTreeRules = require(Rules.SkillTreeRules)
local AlucardTreeMath = require(Rules.AlucardTreeMath)

-- Un árbol de un solo nodo raíz con los efectos dados ({ tipo, valor }).
local function computeWith(effects: { { any } })
	local list = {}
	for _, e in effects do
		table.insert(list, { type = e[1], value = e[2] })
	end
	local tree = { nodes = { { id = "n", displayName = "n", cost = 1, isRoot = true, effects = list } } }
	return SkillTreeRules.Compute(tree, { "n" })
end

describe("Árbol del vampiro: bonos", function()
	it("cada efecto nuevo va a su campo", function()
		local b = computeWith({
			{ "FireRatePercent", 0.05 },
			{ "MagazineExtra", 4 },
			{ "ReloadPercent", 0.1 },
			{ "SilverBullets", 3 },
			{ "Ricochet", 0.5 },
			{ "HeavyShotDamagePercent", 0.15 },
			{ "HeavyShotExplosive", 0.6 },
			{ "HeavyShotExecute", 1 },
			{ "BleedCap", 1 },
			{ "BleedDamageFraction", 0.02 },
			{ "BleedPerHit", 1 },
			{ "Hemorrhage", 5 },
			{ "Contagion", 0.5 },
			{ "BleedFeast", 3 },
			{ "MistTrail", 2 },
			{ "MistAmbush", 5 },
			{ "MistBats", 3 },
			{ "UltKillCooldown", 0.5 },
			{ "UltRiverTide", 1.75 },
			{ "UltBleedHaste", 2 },
			{ "SecondWind", 0.3 },
		})
		local expected = {
			FireRatePercent = 0.05,
			MagazineExtra = 4,
			ReloadPercent = 0.1,
			SilverMultiplier = 3,
			RicochetFraction = 0.5,
			HeavyShotDamagePercent = 0.15,
			HeavyShotExplosiveFraction = 0.6,
			HeavyShotExecuteBonus = 1,
			BleedCapBonus = 1,
			BleedDamageFraction = 0.02,
			BleedPerHitBonus = 1,
			HemorrhageTicks = 5,
			ContagionFraction = 0.5,
			BleedFeastHeal = 3,
			MistTrailStacks = 2,
			MistAmbushMultiplier = 5,
			MistBatsStacks = 3,
			UltKillCooldown = 0.5,
			UltRiverTide = 1.75,
			UltBleedHaste = 2,
			SecondWindFraction = 0.3,
		}
		for field, value in expected do
			expect(b[field]).toBeCloseTo(value, 4)
		end
	end)

	it("los que se suman, se acumulan", function()
		local b = computeWith({
			{ "FireRatePercent", 0.05 },
			{ "FireRatePercent", 0.05 },
			{ "BleedCap", 1 },
			{ "BleedCap", 1 },
			{ "BleedDamageFraction", 0.02 },
			{ "BleedDamageFraction", 0.03 },
			{ "HeavyShotDamagePercent", 0.15 },
			{ "HeavyShotDamagePercent", 0.2 },
		})
		expect(b.FireRatePercent).toBeCloseTo(0.1, 4)
		expect(b.BleedCapBonus).toBe(2)
		expect(b.BleedDamageFraction).toBeCloseTo(0.05, 4)
		expect(b.HeavyShotDamagePercent).toBeCloseTo(0.35, 4)
	end)

	it("Fuego rápido suma cadencia y la penalización fija de daño", function()
		local b = computeWith({ { "FireRatePercent", 0.1 }, { "RapidFire", 0.4 } })
		expect(b.FireRatePercent).toBeCloseTo(0.5, 4)
		expect(b.RapidFirePenalty).toBeCloseTo(AlucardTreeMath.RapidFireDamagePenalty, 4)
		expect(AlucardTreeMath.RapidFireDamagePenalty).toBeCloseTo(0.15, 4)
	end)
end)

describe("AlucardTreeMath", function()
	it("bala de plata cada quinto disparo", function()
		for _, case in { { 5, true }, { 10, true }, { 4, false }, { 6, false }, { 0, false } } do
			expect(AlucardTreeMath.IsSilverShot(case[1])).toBe(case[2])
		end
	end)

	it("el intervalo entre disparos se divide por el bono, con un mínimo", function()
		expect(AlucardTreeMath.FireInterval(0.2, 0)).toBeCloseTo(0.2, 5)
		expect(AlucardTreeMath.FireInterval(0.2, 0.1)).toBeCloseTo(0.2 / 1.1, 5)
		expect(AlucardTreeMath.FireInterval(0.06, 1)).toBeCloseTo(AlucardTreeMath.MinFireInterval, 5)
	end)

	it("la recarga resta la fracción, con un mínimo", function()
		expect(AlucardTreeMath.ReloadTime(1.5, 0)).toBeCloseTo(1.5, 5)
		expect(AlucardTreeMath.ReloadTime(1.5, 0.2)).toBeCloseTo(1.2, 5)
		expect(AlucardTreeMath.ReloadTime(0.35, 0.5)).toBeCloseTo(AlucardTreeMath.MinReloadSeconds, 5)
	end)

	it("el disparo pesado aplica Calibre y Ejecución", function()
		expect(AlucardTreeMath.HeavyShotDamage(100, 0, 0, 0.1)).toBe(100)
		expect(AlucardTreeMath.HeavyShotDamage(100, 0.5, 0, 0.1)).toBe(150)
		expect(AlucardTreeMath.HeavyShotDamage(100, 0.5, 1, 0.29)).toBe(300) -- bajo el 30%: x2
		expect(AlucardTreeMath.HeavyShotDamage(100, 0.5, 1, 0.3)).toBe(150) -- justo en el 30% no ejecuta
	end)

	it("Contagio pasa la mitad, redondeando hacia arriba", function()
		expect(AlucardTreeMath.ContagionStacks(5, 0.5)).toBe(3)
		expect(AlucardTreeMath.ContagionStacks(4, 0.5)).toBe(2)
		expect(AlucardTreeMath.ContagionStacks(1, 0.5)).toBe(1)
		expect(AlucardTreeMath.ContagionStacks(0, 0.5)).toBe(0)
		expect(AlucardTreeMath.ContagionStacks(6, 0)).toBe(0)
	end)

	it("Sed insaciable se detiene en el tope", function()
		expect(AlucardTreeMath.KillCooldownStep(0, 0.5)).toBeCloseTo(0.5, 5)
		expect(AlucardTreeMath.KillCooldownStep(9.8, 0.5)).toBeCloseTo(0.2, 4)
		expect(AlucardTreeMath.KillCooldownStep(10, 0.5)).toBeCloseTo(0, 5)
		expect(AlucardTreeMath.UltKillCooldownCap).toBeCloseTo(10, 5)
	end)

	it("Segundo aliento deja la fracción de la vida, al menos uno", function()
		expect(AlucardTreeMath.SecondWindHealth(100, 0.3)).toBe(30)
		expect(AlucardTreeMath.SecondWindHealth(2, 0.3)).toBe(1)
	end)

	it("la penalización de Fuego rápido se aplica aunque el daño sea chico", function()
		expect(AlucardTreeMath.DamageAfterPenalty(20, 0.15)).toBe(17)
		expect(AlucardTreeMath.DamageAfterPenalty(20, 0)).toBe(20)
		expect(AlucardTreeMath.DamageAfterPenalty(1, 0.15)).toBe(1)
	end)

	it("Scale nunca baja de uno", function()
		expect(AlucardTreeMath.Scale(10, 3)).toBe(30)
		expect(AlucardTreeMath.Scale(10, 0.5)).toBe(5)
		expect(AlucardTreeMath.Scale(1, 0.5)).toBe(1)
	end)
end)
