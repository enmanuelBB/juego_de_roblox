-- Traducido del test de DPS de DualBarrelTests.cs y de BalanceTests.cs (Unity).
-- BalanceTests protege el balance entre el vampiro y la maga con los números REALES de los assets: si alguien cambia
-- un valor y un personaje se descompensa, falla. Se comparan 6 puntos de progreso (0%, 20%... 100% de las mejoras).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local Data = ReplicatedStorage.Shared.Data
local GameData = require(Data.GameData)
local UpgradeType = require(Data.UpgradeType)
local Weapon = require(Data.WeaponDefinition)
local Staff = require(Data.StaffDefinition)
local CombatMath = require(ReplicatedStorage.Shared.Rules.CombatMath)
local Mathf = require(ReplicatedStorage.Shared.Util.Mathf)

describe("CombatMath: dos cañones", function()
	local function gun(barrels: number)
		return GameData.New("WeaponDefinition", {
			magazineSize = 12,
			barrels = barrels,
			fireRate = 0.2,
			reloadTime = 1.5,
			damage = 10,
			fireRateUpgrade = GameData.New("UpgradeStat", { step = 0.02, limit = 0.05, maxLevel = 5 }),
			reloadUpgrade = GameData.New("UpgradeStat", { step = 0.15, limit = 0.5, maxLevel = 5 }),
			damageUpgrade = GameData.New("UpgradeStat", { step = 1, maxLevel = 10 }),
		})
	end

	it("dos cañones que se turnan no duplican el DPS, solo recargan menos seguido", function()
		local one, two = gun(1), gun(2)

		-- nivel 0: una pistola 12×10 ÷ (12×0,2 + 1,5) = 30,77; dos pistolas 24×10 ÷ (24×0,2 + 1,5) = 38,10
		expect(CombatMath.GunSustainedDps(one, 0, 0, 0)).toBeCloseTo(30.769, 2)
		expect(CombatMath.GunSustainedDps(two, 0, 0, 0)).toBeCloseTo(38.095, 2)

		for _, level in { 0, 3, 5 } do
			local single = CombatMath.GunSustainedDps(one, level, level, level * 2)
			local dual = CombatMath.GunSustainedDps(two, level, level, level * 2)
			expect(dual > single).toBe(true) -- recarga menos veces
			expect(dual < single * 1.4).toBe(true) -- pero NO el doble
		end
	end)
end)

describe("Balance entre el vampiro y la maga (assets reales)", function()
	local alucard = GameData.Character("alucard")
	local dualPistols = GameData.Weapon(alucard.startingWeapons[1])
	local staff = GameData.Weapon("Baston")

	local PROGRESS = { 0, 0.2, 0.4, 0.6, 0.8, 1 }

	local function levels(weapon, progress: number): (number, number, number)
		local max = CombatMath.MaxLevels(weapon)
		return Mathf.RoundToInt(max[1] * progress),
			Mathf.RoundToInt(max[2] * progress),
			Mathf.RoundToInt(max[3] * progress)
	end

	local function alucardDps(p: number): number
		local f, r, d = levels(dualPistols, p)
		return CombatMath.GunSustainedDps(dualPistols, f, r, d)
	end

	local function mageDps(p: number, targets: number): number
		local f, r, d = levels(staff, p)
		return CombatMath.StaffSustainedDps(staff, f, r, d, targets)
	end

	it("el vampiro lleva una sola arma: dos pistolas con 24 balas", function()
		expect(#alucard.startingWeapons).toBe(1)
		expect(dualPistols.id).toBe("Pistola")
		expect(dualPistols.barrels).toBe(2) -- dos pistolas que se turnan
		expect(dualPistols.magazineSize).toBe(12) -- 12 balas en cada una
		expect(dualPistols.barrels * dualPistols.magazineSize).toBe(24) -- 24 balas en total
	end)

	it("el M16 sigue en el proyecto pero ningún personaje lo usa", function()
		expect(GameData.Weapon("M16")).never.toBe(nil) -- el M16 se conserva para un personaje futuro
		for _, character in GameData.Characters do
			expect(table.find(character.startingWeapons, "M16")).toBe(nil)
		end
	end)

	it("contra un enemigo, el vampiro es más fuerte (conserva el rol de daño a un objetivo)", function()
		for _, p in PROGRESS do
			local ratio = mageDps(p, 1) / alucardDps(p)
			expect(ratio >= 0.60 and ratio <= 0.90).toBe(true)
		end
	end)

	it("en una fila de cuatro, la maga es más fuerte (conserva el rol contra la horda)", function()
		for _, p in PROGRESS do
			local ratio = mageDps(p, CombatMath.LineTargets) / alucardDps(p)
			expect(ratio >= 1.0 and ratio <= 1.5).toBe(true)
		end
	end)

	it("la maga gana claramente con las filas", function()
		for _, p in PROGRESS do
			expect(mageDps(p, CombatMath.LineTargets) / mageDps(p, 1) > 1.4).toBe(true)
		end
	end)

	it(
		"la habilidad de la maga mata de un golpe a un enemigo normal pero no a un tanque, en nivel cero",
		function()
			local normal = GameData.Enemy("enemy_normal")
			local tank = GameData.Enemy("enemy_tank")
			expect(Staff.AbilityDamageAt(staff, 0) >= normal.maxHealth).toBe(true)
			expect(Staff.AbilityDamageAt(staff, 0) < tank.maxHealth).toBe(true)
		end
	)

	it("las mejoras de la maga cuestan lo mismo que las de un arma", function()
		for _, kind in { UpgradeType.FireRate, UpgradeType.Reload, UpgradeType.Damage } do
			local gunStat = Weapon.GetUpgrade(dualPistols, kind)
			local mageStat = Weapon.GetUpgrade(staff, kind)
			expect(mageStat.basePrice).toBe(gunStat.basePrice)
			expect(mageStat.priceIncrease).toBe(gunStat.priceIncrease)
			expect(mageStat.maxLevel).toBe(gunStat.maxLevel)
		end
	end)

	it("la mejora de daño tiene veinte niveles en las pistolas y en el bastón", function()
		expect(Weapon.GetUpgrade(dualPistols, UpgradeType.Damage).maxLevel).toBe(20)
		expect(Weapon.GetUpgrade(staff, UpgradeType.Damage).maxLevel).toBe(20)
	end)

	it("el maná importa: la habilidad no se puede usar sin parar", function()
		-- Si la regeneración fuera tan alta que el maná nunca limita, el maná sería decoración.
		expect(staff.abilityManaCost / Staff.ManaRegenAt(staff, 0) > Staff.AbilityCooldownAt(staff, 0)).toBe(
			true
		)
	end)
end)
