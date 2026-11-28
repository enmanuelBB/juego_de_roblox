-- Traducido de Assets/Tests/EditMode/AbilityDefinitionTests.cs (Unity).
-- Fuera, a propósito: los que miran el ícono (recurso de Unity, no se convierte), el de los números del enum
-- AbilityKind (en Roblox los tipos son texto) y el de "Id usa el nombre del asset" (lo resuelve el conversor).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect, beforeEach =
	JestGlobals.describe, JestGlobals.it, JestGlobals.expect, JestGlobals.beforeEach

local Data = ReplicatedStorage.Shared.Data
local GameData = require(Data.GameData)
local Ability = require(Data.AbilityDefinition)

local function flame()
	return GameData.New("AbilityDefinition", {
		kind = "FlameBurst",
		cooldown = 8,
		range = 5,
		coneDegrees = 90,
		damageMultiplier = 2,
		damagePerRank = 0.25,
		duration = 4,
		durationPerRank = 0.5,
		cooldownPerRank = 0.5,
		burnDamageFractionPerSecond = 0.6,
		burnTickSeconds = 0.5,
	})
end

local function dash()
	return GameData.New("AbilityDefinition", {
		kind = "Dash",
		cooldown = 7,
		cooldownPerRank = 0.4,
		damageMultiplier = 3,
		damagePerRank = 0.25,
		dashDistance = 6,
		dashSeconds = 0.35,
		riseSeconds = 0.25,
		shotRange = 25,
	})
end

local function berserk()
	return GameData.New("AbilityDefinition", {
		kind = "Berserk",
		cooldown = 25,
		cooldownPerRank = 3,
		damageMultiplier = 1.4,
		damagePerRank = 0.1,
		drainFractionPerSecond = 0.02,
		drainPerRank = 0,
	})
end

describe("AbilityDefinition: disparo pesado y definitiva del vampiro", function()
	local ability

	beforeEach(function()
		ability = GameData.New("AbilityDefinition")
	end)

	it("el disparo pesado hace seis veces la bala por defecto", function()
		for _, case in { { 20, 120 }, { 30, 180 }, { 1, 6 } } do
			expect(Ability.DamageFor(ability, case[1])).toBe(case[2])
		end
	end)

	it("el daño sigue al multiplicador", function()
		ability.damageMultiplier = 2.5
		expect(Ability.DamageFor(ability, 20)).toBe(50)
	end)

	it("el daño es al menos uno", function()
		ability.damageMultiplier = 0
		expect(Ability.DamageFor(ability, 20)).toBe(1)
	end)

	it("los valores por defecto son los del diseño", function()
		expect(ability.bleedStacks).toBe(3)
		expect(ability.speedMultiplier).toBeCloseTo(1.6, 3)
		expect(ability.lifeSteal).toBeCloseTo(0.5, 3)
	end)

	it("el robo de vida es la mitad del daño directo", function()
		for _, case in { { 20, 10 }, { 120, 60 }, { 0, 0 } } do
			expect(Ability.LifeStealFor(ability, case[1])).toBe(case[2])
		end
	end)

	it("la explosión hace el sesenta por ciento a los vecinos, mínimo uno", function()
		expect(Ability.ExplosionDamageFor(ability, 20)).toBe(12)
		expect(Ability.ExplosionDamageFor(ability, 1)).toBe(1)
	end)

	it("la definitiva duplica las pilas de sangrado por disparo", function()
		for _, case in { { 1, 2 }, { 3, 6 }, { 0, 0 } } do
			expect(Ability.BoostedBleed(ability, case[1])).toBe(case[2])
		end
	end)

	it("los valores por defecto de la definitiva son los del diseño", function()
		expect(ability.explosionRadius).toBeCloseTo(2.5, 3)
		expect(ability.explosionBleedStacks).toBe(2)
		expect(ability.riverTickSeconds).toBeCloseTo(2, 3)
	end)
end)

describe("AbilityDefinition: llamarada del espadachín", function()
	it("el daño es el de la espada por el multiplicador del rango", function()
		for _, case in { { 30, 1, 60 }, { 30, 5, 90 }, { 80, 1, 160 }, { 0, 1, 1 } } do
			expect(Ability.FlameDamageFor(flame(), case[1], case[2])).toBe(case[3]) -- x3 en el rango 5
		end
	end)

	it("con Furia el daño se duplica", function()
		expect(Ability.FlameDamageFor(flame(), 30, 1, 2)).toBe(120)
	end)

	it("cada tick de quemadura es el sesenta por ciento de la espada por segundo", function()
		for _, case in { { 30, 9 }, { 80, 24 }, { 1, 1 } } do -- 30 x 0,6 x 0,5; mínimo 1
			expect(Ability.BurnTickDamageFor(flame(), case[1])).toBe(case[2])
		end
	end)

	it("con Furia el tick de quemadura se duplica", function()
		expect(Ability.BurnTickDamageFor(flame(), 30, 2)).toBe(18)
	end)

	it("los rangos alargan la quemadura y acortan el enfriamiento", function()
		for _, case in { { 1, 4, 8 }, { 3, 5, 7 }, { 5, 6, 6 } } do
			expect(Ability.BurnSecondsAt(flame(), case[1])).toBeCloseTo(case[2], 4)
			expect(Ability.CooldownAt(flame(), case[1])).toBeCloseTo(case[3], 4)
		end
	end)

	it("la descripción del rango menciona el daño, la quemadura y el enfriamiento", function()
		local text = Ability.DescribeRank(flame(), 1)
		expect(text).toContain("x2")
		expect(text).toContain("quema 4")
		expect(text).toContain("8")
	end)

	it("los valores por defecto de la llamarada son los del diseño", function()
		local ability = GameData.New("AbilityDefinition")
		expect(ability.coneDegrees).toBeCloseTo(90, 4)
		expect(ability.burnDamageFractionPerSecond).toBeCloseTo(0.6, 4)
		expect(ability.burnTickSeconds).toBeCloseTo(0.5, 4)
	end)
end)

describe("AbilityDefinition: embestida y armadura del espadachín", function()
	it("el disparo de la embestida es el daño de la espada por el multiplicador del rango", function()
		for _, case in { { 30, 1, 90 }, { 80, 1, 240 }, { 80, 5, 320 }, { 0, 1, 1 } } do
			expect(Ability.SwordScaledDamageFor(dash(), case[1], case[2])).toBe(case[3]) -- x4 en el rango 5
		end
	end)

	it("con Furia el disparo de la embestida se duplica", function()
		expect(Ability.SwordScaledDamageFor(dash(), 30, 1, 2)).toBe(180)
	end)

	it("el enfriamiento de la embestida baja con el rango", function()
		expect(Ability.CooldownAt(dash(), 1)).toBeCloseTo(7, 4)
		expect(Ability.CooldownAt(dash(), 5)).toBeCloseTo(5.4, 4)
	end)

	it("la descripción de la embestida menciona el daño y el enfriamiento", function()
		local text = Ability.DescribeRank(dash(), 1)
		expect(text).toContain("x3")
		expect(text).toContain("7")
	end)

	it("el daño de la armadura crece con el rango", function()
		for _, case in { { 1, 1.4 }, { 2, 1.5 }, { 3, 1.6 } } do
			expect(Ability.BerserkDamageAt(berserk(), case[1])).toBeCloseTo(case[2], 4)
		end
	end)

	it("el drenaje de la armadura no baja con el rango", function()
		for rank = 1, 3 do
			expect(Ability.BerserkDrainAt(berserk(), rank)).toBeCloseTo(0.02, 4)
		end
	end)

	it("el drenaje nunca es negativo", function()
		local b = berserk()
		b.drainPerRank = 0.05
		expect(Ability.BerserkDrainAt(b, 3)).toBeCloseTo(0, 4)
	end)

	it("el enfriamiento de la armadura baja con el rango", function()
		for _, case in { { 1, 25 }, { 2, 22 }, { 3, 19 } } do
			expect(Ability.CooldownAt(berserk(), case[1])).toBeCloseTo(case[2], 4)
		end
	end)

	it("la descripción de la armadura menciona daño, drenaje y enfriamiento (con coma decimal)", function()
		local text = Ability.DescribeRank(berserk(), 1)
		expect(text).toContain("1,4")
		expect(text).toContain("2%")
		expect(text).toContain("25")
	end)

	it("los valores por defecto de la embestida y la armadura son los del diseño", function()
		local ability = GameData.New("AbilityDefinition")
		expect(ability.dashDistance).toBeCloseTo(6, 4)
		expect(ability.dashSeconds).toBeCloseTo(0.35, 4)
		expect(ability.riseSeconds).toBeCloseTo(0.25, 4)
		expect(ability.shotRange).toBeCloseTo(25, 4)
		expect(ability.roarRadius).toBeCloseTo(4, 4)
		expect(ability.roarStunSeconds).toBeCloseTo(1.5, 4)
		expect(ability.damageTakenMultiplier).toBeCloseTo(0.5, 4)
		expect(ability.cadenceMultiplier).toBeCloseTo(0.5, 4)
		expect(ability.furyGainMultiplier).toBeCloseTo(2, 4)
		expect(ability.swingArcDegrees).toBeCloseTo(360, 4)
	end)
end)

describe("Habilidades del espadachín (assets reales)", function()
	it("la llamarada tiene los valores del diseño y el espadachín la lleva en la Q", function()
		local flameAsset = GameData.Ability("Llamarada")
		expect(flameAsset).never.toBe(nil)
		expect(flameAsset.kind).toBe("FlameBurst")
		expect(flameAsset.range).toBeCloseTo(5, 4)
		expect(flameAsset.coneDegrees).toBeCloseTo(90, 4)
		expect(flameAsset.damageMultiplier).toBeCloseTo(2, 4)
		expect(flameAsset.duration).toBeCloseTo(4, 4)
		expect(flameAsset.cooldown).toBeCloseTo(8, 4)
		expect(flameAsset.damagePerRank).toBeCloseTo(0.25, 4)
		expect(flameAsset.durationPerRank).toBeCloseTo(0.5, 4)
		expect(flameAsset.cooldownPerRank).toBeCloseTo(0.5, 4)
		expect(GameData.Character("guts").abilities[1]).toBe("Llamarada")
	end)

	it(
		"la embestida y la armadura tienen los valores del diseño y el espadachín las lleva en la E y la F",
		function()
			local dashAsset = GameData.Ability("Embestida")
			local armor = GameData.Ability("Armadura")
			expect(dashAsset.kind).toBe("Dash")
			expect(dashAsset.cooldown).toBeCloseTo(9.6, 4) -- 2026-10-17: antes 7 s; con todo al máximo, 6 s
			expect(dashAsset.damageMultiplier).toBeCloseTo(3, 4)
			expect(dashAsset.dashDistance).toBeCloseTo(6, 4)
			expect(armor.kind).toBe("Berserk")
			expect(armor.cooldown).toBeCloseTo(25, 4)
			expect(armor.damageMultiplier).toBeCloseTo(1.4, 4)
			expect(armor.drainFractionPerSecond).toBeCloseTo(0.02, 4)
			expect(armor.drainPerRank).toBeCloseTo(0, 6)
			expect(armor.swingArcDegrees).toBeCloseTo(360, 4)
			expect(GameData.Character("guts").abilities).toEqual({ "Llamarada", "Embestida", "Armadura" })
		end
	)
end)
