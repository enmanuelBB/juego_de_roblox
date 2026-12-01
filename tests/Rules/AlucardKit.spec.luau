-- Traducido de las cuentas de Alucard de Assets/Scripts/Gameplay/Player/PlayerAbilities.cs (FireHeavyBullet,
-- AfterBulletHit y HealFromDamage) (Unity), sin los bonos del árbol (fase 3, opción A).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local Shared = ReplicatedStorage.Shared
local AlucardKit = require(Shared.Rules.AlucardKit)
local GameData = require(Shared.Data.GameData)
local AbilityDefinition = require(Shared.Data.AbilityDefinition)
local WeaponDefinition = require(Shared.Data.WeaponDefinition)
local Mathf = require(Shared.Util.Mathf)

local pistol = GameData.Weapon("Pistola")
local heavy = GameData.Ability("DisparoPesado")
local ultimate = GameData.Ability("Definitiva")

describe("AlucardKit", function()
	it("el disparo pesado de rango 1 hace 6 veces la bala", function()
		expect(AlucardKit.HeavyShotDamage(heavy, 10, 1)).toBe(AbilityDefinition.DamageFor(heavy, 10, 1))
		expect(AlucardKit.HeavyShotDamage(heavy, 10, 1)).toBe(60)
	end)

	it("una bala básica sin definitiva solo suma el sangrado del arma", function()
		local hit = AlucardKit.BulletHit(pistol, 0, nil)
		expect(hit.Stacks).toBe(WeaponDefinition.BleedPerHitAt(pistol, 0))
		expect(hit.Splash).toBe(0)
	end)

	it("con la definitiva la bala sangra el doble y explota en área", function()
		local hit = AlucardKit.BulletHit(pistol, 0, ultimate)
		local base = WeaponDefinition.BleedPerHitAt(pistol, 0)
		expect(hit.Stacks).toBe(AbilityDefinition.BoostedBleed(ultimate, base))
		expect(hit.Stacks).toBe(base * 2)
		expect(hit.Splash).toBe(6) -- 60% de 10
		expect(hit.SplashRadius).toBe(2.5)
		expect(hit.SplashStacks).toBe(2)
	end)

	-- Fase 6: el daño y el sangrado se mejoran por separado en la estación (WeaponState.Damage y BleedPerHit de Unity).
	it("la explosión sale del daño de la bala mejorada y las pilas del nivel de sangrado", function()
		local hit = AlucardKit.BulletHit(pistol, 2, ultimate, 20)
		expect(hit.Splash).toBe(12) -- 60% de 20
		expect(hit.Stacks).toBe(
			AbilityDefinition.BoostedBleed(ultimate, WeaponDefinition.BleedPerHitAt(pistol, 2))
		)
		expect(hit.Stacks).toBe(6) -- (1 + 2) x 2
	end)

	it("el robo de vida cura una parte del daño hecho", function()
		local expected = Mathf.RoundToInt(16 * AbilityDefinition.LifeStealAt(ultimate, 1))
		expect(AlucardKit.LifeSteal(ultimate, 1, 16)).toBe(expected)
		expect(AlucardKit.LifeSteal(ultimate, 1, 16)).toBe(8) -- 50%
		expect(AlucardKit.LifeSteal(ultimate, 1, 0)).toBe(0)
	end)

	it("el robo de vida sale del daño nominal: la bala más una explosión por cada vecino", function()
		-- AfterBulletHit de Unity: direct = bullet, y direct += splash por cada vecino, aunque al enemigo le quede poca vida
		expect(AlucardKit.DirectDamage(20, 8, 0)).toBe(20)
		expect(AlucardKit.DirectDamage(20, 8, 3)).toBe(44)
	end)
end)
