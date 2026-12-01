-- Cuentas del kit de Guts: espada (Shooting.cs SwingSword y WeaponState.Damage), Llamarada (FlameBurst.cs), salva de la
-- Embestida (GutsDash.cs) y Armadura (BerserkArmor.cs) de Unity, sin los bonos del árbol (fase 5, kit base).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local Shared = ReplicatedStorage.Shared
local GutsKit = require(Shared.Rules.GutsKit)
local GameData = require(Shared.Data.GameData)
local AbilityDefinition = require(Shared.Data.AbilityDefinition)
local WeaponDefinition = require(Shared.Data.WeaponDefinition)
local Mathf = require(Shared.Util.Mathf)

local sword = GameData.Weapon("Espada")
local flame = GameData.Ability("Llamarada")
local dash = GameData.Ability("Embestida")
local armor = GameData.Ability("Armadura")

describe("GutsKit", function()
	it("la espada sin armadura hace el daño del arma", function()
		expect(GutsKit.SwordDamage(sword, 0, 1)).toBe(WeaponDefinition.DamageAt(sword, 0))
		expect(GutsKit.SwordDamage(sword, 0, 1)).toBe(30)
	end)

	it("con la armadura el daño se multiplica y nunca baja del base", function()
		local multiplier = AbilityDefinition.BerserkDamageAt(armor, 1)
		expect(GutsKit.SwordDamage(sword, 0, multiplier)).toBe(Mathf.RoundToInt(30 * multiplier))
		expect(GutsKit.SwordDamage(sword, 0, multiplier)).toBe(42) -- x1,4
		expect(GutsKit.SwordDamage(sword, 0, 0.5)).toBe(30)
	end)

	it("el golpe potenciado por la Furia hace el doble", function()
		expect(GutsKit.Empower(30, sword)).toBe(Mathf.RoundToInt(30 * sword.furyDamageMultiplier))
		expect(GutsKit.Empower(30, sword)).toBe(60)
	end)

	it("la armadura acelera los golpes", function()
		expect(GutsKit.SwingInterval(sword, 0, 1)).toBeCloseTo(1.2, 5)
		expect(GutsKit.SwingInterval(sword, 0, armor.cadenceMultiplier)).toBeCloseTo(0.6, 5)
	end)

	it("con la armadura el golpe es de 360 grados", function()
		expect(GutsKit.SwingArc(sword, nil)).toBe(120)
		expect(GutsKit.SwingArc(sword, armor.swingArcDegrees)).toBe(360)
		expect(GutsKit.SwingArc(sword, 60)).toBe(120)
	end)

	it("la Furia sube por enemigo golpeado con tope por golpe y la armadura la dobla", function()
		expect(GutsKit.FuryGain(sword, 0, 1)).toBe(0)
		expect(GutsKit.FuryGain(sword, 2, 1)).toBe(10)
		expect(GutsKit.FuryGain(sword, 10, 1)).toBe(20)
		expect(GutsKit.FuryGain(sword, 2, armor.furyGainMultiplier)).toBe(20)
	end)

	it("la llamarada daña y quema con el daño de la espada", function()
		local burst = GutsKit.Flame(flame, 1, 30, false, sword)
		expect(burst.Damage).toBe(AbilityDefinition.FlameDamageFor(flame, 30, 1))
		expect(burst.Damage).toBe(60)
		expect(burst.Tick).toBe(9) -- 30 x 0,6 por segundo x 0,5 s
		expect(burst.Seconds).toBe(AbilityDefinition.BurnSecondsAt(flame, 1))
		expect(burst.TickSeconds).toBe(0.5)
	end)

	it("la llamarada potenciada dobla el daño inicial y el de cada tick", function()
		local burst = GutsKit.Flame(flame, 1, 30, true, sword)
		expect(burst.Damage).toBe(120)
		expect(burst.Tick).toBe(18)
	end)

	it("el disparo de la embestida escala con la espada y la Furia", function()
		expect(GutsKit.DashShotDamage(dash, 1, 30, false, sword)).toBe(90)
		expect(GutsKit.DashShotDamage(dash, 1, 30, true, sword)).toBe(180)
	end)

	it("la embestida es invulnerable durante el dash, al levantarse y en la salva", function()
		expect(GutsKit.InvulnerableSeconds(dash, 1)).toBeCloseTo(0.6, 5)
		expect(GutsKit.InvulnerableSeconds(dash, 3)).toBeCloseTo(0.84, 5)
	end)
end)
