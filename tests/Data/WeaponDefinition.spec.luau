-- Traducido de StaffDefinitionTests (CombatTests.cs), DualBarrelTests.cs, SwordDefinitionTests.cs, BleedUpgradeTests.cs
-- y de las fórmulas del bastón en FrierenKitTests.cs (Unity). Las definiciones se crean con GameData.New, que pone los
-- mismos valores iniciales que ScriptableObject.CreateInstance en Unity.
-- Fuera, a propósito: los tests de CharacterInfo.Describe (texto de la ficha: va con la UI) y el de WeaponSave
-- (va con el guardado).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect, beforeEach =
	JestGlobals.describe, JestGlobals.it, JestGlobals.expect, JestGlobals.beforeEach

local Data = ReplicatedStorage.Shared.Data
local GameData = require(Data.GameData)
local UpgradeType = require(Data.UpgradeType)
local UpgradeStat = require(Data.UpgradeStat)
local Weapon = require(Data.WeaponDefinition)
local Sword = require(Data.SwordDefinition)
local Staff = require(Data.StaffDefinition)
local Mathf = require(ReplicatedStorage.Shared.Util.Mathf)

local function stat(fields)
	return GameData.New("UpgradeStat", fields)
end

describe("StaffDefinition", function()
	local staff

	beforeEach(function()
		staff = GameData.New("StaffDefinition", {
			damage = 8,
			fireRate = 0.35,
			fireRateUpgrade = stat({ step = 0.03, limit = 0.2, maxLevel = 5 }),
			reloadUpgrade = stat({ step = 0.8, maxLevel = 5 }),
			damageUpgrade = stat({ step = 0.1, maxLevel = 10 }),
			manaRegen = 4,
			abilityDamage = 40,
			abilityCooldown = 3,
			cooldownStep = 0.3,
			cooldownLimit = 1.5,
		})
	end)

	it("no usa munición y nombra sus mejoras", function()
		expect(Weapon.UsesAmmo(staff)).toBe(false)
		expect(Weapon.UpgradeLabel(staff, UpgradeType.FireRate)).toBe("Cadencia")
		expect(Weapon.UpgradeLabel(staff, UpgradeType.Reload)).toBe("Maná")
		expect(Weapon.UpgradeLabel(staff, UpgradeType.Damage)).toBe("Poder")
	end)

	it("el nivel de Poder multiplica el daño básico y el de la habilidad", function()
		expect(Weapon.DamageAt(staff, 0)).toBe(8)
		expect(Weapon.DamageAt(staff, 10)).toBe(16)
		expect(Staff.AbilityDamageAt(staff, 0)).toBe(40)
		expect(Staff.AbilityDamageAt(staff, 10)).toBe(80)
	end)

	it("el nivel de Maná sube la regeneración y baja el enfriamiento hasta el límite", function()
		expect(Staff.ManaRegenAt(staff, 0)).toBeCloseTo(4, 3)
		expect(Staff.ManaRegenAt(staff, 5)).toBeCloseTo(8, 3)
		expect(Staff.AbilityCooldownAt(staff, 0)).toBeCloseTo(3, 3)
		expect(Staff.AbilityCooldownAt(staff, 5)).toBeCloseTo(1.5, 3)
		expect(Staff.AbilityCooldownAt(staff, 50)).toBeCloseTo(1.5, 3)
	end)

	it("el nivel de Cadencia acelera el disparo básico hasta el límite", function()
		expect(Weapon.FireRateAt(staff, 0)).toBeCloseTo(0.35, 3)
		expect(Weapon.FireRateAt(staff, 5)).toBeCloseTo(0.2, 3)
		expect(Weapon.FireRateAt(staff, 50)).toBeCloseTo(0.2, 3)
	end)

	it("el arma de fuego conserva sus fórmulas", function()
		local gun = GameData.New("WeaponDefinition", {
			damage = 10,
			fireRate = 0.2,
			reloadTime = 1.5,
			fireRateUpgrade = stat({ step = 0.02, limit = 0.05 }),
			reloadUpgrade = stat({ step = 0.15, limit = 0.5 }),
			damageUpgrade = stat({ step = 1 }),
		})

		expect(Weapon.UsesAmmo(gun)).toBe(true)
		expect(Weapon.DamageAt(gun, 10)).toBe(20)
		expect(Weapon.FireRateAt(gun, 5)).toBeCloseTo(0.1, 3)
		expect(Weapon.ReloadTimeAt(gun, 5)).toBeCloseTo(0.75, 3)
		expect(Weapon.FireRateAt(gun, 50)).toBeCloseTo(0.05, 3)
	end)
end)

-- De FrierenKitTests.cs
describe("StaffDefinition: rayo cargado", function()
	local function newStaff()
		local staff = GameData.New("StaffDefinition", {
			zoltraakDamage = 45,
			zoltraakMinDamageFraction = 0.4,
			zoltraakMinRadius = 2.5,
			zoltraakMaxRadius = 4,
		})
		staff.damageUpgrade.step = 0.3
		return staff
	end

	it("el daño va del cuarenta por ciento al completo", function()
		local staff = newStaff()
		expect(Staff.ZoltraakDamageAt(staff, 0, 0)).toBe(18)
		expect(Staff.ZoltraakDamageAt(staff, 0, 1)).toBe(45)
		expect(Staff.ZoltraakDamageAt(staff, 0, 0.5)).toBe(Mathf.RoundToInt(45 * 0.7))
	end)

	it("el daño escala con el Poder", function()
		local staff = newStaff()
		expect(Staff.ZoltraakDamageAt(staff, 2, 1)).toBe(Mathf.RoundToInt(45 * 1.6)) -- Poder 2: +30% por nivel
	end)

	it("el radio crece con la carga", function()
		local staff = newStaff()
		expect(Staff.ZoltraakRadiusAt(staff, 0)).toBeCloseTo(2.5, 4)
		expect(Staff.ZoltraakRadiusAt(staff, 1)).toBeCloseTo(4, 4)
		expect(Staff.ZoltraakRadiusAt(staff, 0.5)).toBeCloseTo(3.25, 4)
		expect(Staff.ZoltraakRadiusAt(staff, 9)).toBeCloseTo(4, 4) -- la carga se limita a 1
	end)
end)

-- De DualBarrelTests.cs
describe("WeaponDefinition: varios cañones", function()
	local function gun(barrels: number)
		return GameData.New("WeaponDefinition", {
			weaponName = "Pistolas",
			magazineSize = 12,
			barrels = barrels,
			fireRate = 0.2,
			reloadTime = 1.5,
			damage = 10,
			fireRateUpgrade = stat({ step = 0.02, limit = 0.05, maxLevel = 5 }),
			reloadUpgrade = stat({ step = 0.15, limit = 0.5, maxLevel = 5 }),
			damageUpgrade = stat({ step = 1, maxLevel = 10 }),
		})
	end

	it("un arma nueva tiene un cañón", function()
		expect(GameData.New("WeaponDefinition").barrels).toBe(1)
	end)

	it("dos cañones no cambian la cadencia, la recarga ni el daño por bala", function()
		local one, two = gun(1), gun(2)

		expect(Weapon.FireRateAt(one, 3)).toBeCloseTo(Weapon.FireRateAt(two, 3), 4)
		expect(Weapon.ReloadTimeAt(one, 3)).toBeCloseTo(Weapon.ReloadTimeAt(two, 3), 4)
		expect(Weapon.DamageAt(one, 7)).toBe(Weapon.DamageAt(two, 7))
	end)
end)

-- De SwordDefinitionTests.cs
describe("SwordDefinition", function()
	local made

	beforeEach(function()
		made = GameData.New("SwordDefinition", {
			fireRate = 1.2,
			fireRateUpgrade = stat({ step = 0.12, limit = 0.6, maxLevel = 5 }),
			reloadUpgrade = stat({ step = 0.03, maxLevel = 5 }),
			stunChanceCap = 0.30,
			damage = 30,
			damageUpgrade = stat({ step = 5, maxLevel = 10 }),
		})
	end)

	it("la probabilidad de aturdir crece tres puntos por nivel, quince al máximo", function()
		for _, case in { { 0, 0 }, { 1, 0.03 }, { 5, 0.15 } } do
			expect(Sword.StunChanceAt(made, case[1])).toBeCloseTo(case[2], 4)
		end
	end)

	it("la probabilidad de aturdir suma el bono del árbol, treinta al máximo", function()
		expect(Sword.StunChanceAt(made, 5, 0.15)).toBeCloseTo(0.30, 4)
	end)

	it("la probabilidad de aturdir nunca pasa el tope del treinta por ciento", function()
		expect(Sword.StunChanceAt(made, 5, 5)).toBeCloseTo(0.30, 4)
		expect(Sword.StunChanceAt(made, 5, 0.20)).toBeCloseTo(0.30, 4)
	end)

	it("el tiempo entre golpes se acorta con la cadencia", function()
		for _, case in { { 0, 1.2 }, { 1, 1.08 }, { 5, 0.6 } } do
			expect(Weapon.FireRateAt(made, case[1])).toBeCloseTo(case[2], 4)
		end
	end)

	it("el tiempo entre golpes nunca baja del límite", function()
		expect(Weapon.FireRateAt(made, 50)).toBeCloseTo(0.6, 4)
	end)

	it("el daño suma cinco por nivel", function()
		expect(Weapon.DamageAt(made, 0)).toBe(30)
		expect(Weapon.DamageAt(made, 10)).toBe(80)
	end)

	it("la espada no tiene munición ni sangrado", function()
		expect(Weapon.UsesAmmo(made)).toBe(false)
		expect(Weapon.AppliesBleed(made)).toBe(false)
	end)

	it("los nombres de las tres mejoras", function()
		expect(Weapon.UpgradeLabel(made, UpgradeType.FireRate)).toBe("Cadencia")
		expect(Weapon.UpgradeLabel(made, UpgradeType.Reload)).toBe("Aturdir")
		expect(Weapon.UpgradeLabel(made, UpgradeType.Damage)).toBe("Daño")
	end)
end)

-- De BleedUpgradeTests.cs
describe("WeaponDefinition: mejora de sangrado", function()
	local gun

	beforeEach(function()
		gun = GameData.New("WeaponDefinition")
	end)

	local function total(upgrade): number
		local sum = 0
		for level = 0, upgrade.maxLevel - 1 do
			sum += UpgradeStat.PriceAt(upgrade, level)
		end
		return sum
	end

	it("las pilas por impacto empiezan en uno y suben uno por nivel", function()
		expect(Weapon.BleedPerHitAt(gun, 0)).toBe(1)
		expect(Weapon.BleedPerHitAt(gun, 1)).toBe(2)
		expect(Weapon.BleedPerHitAt(gun, 10)).toBe(11)
	end)

	it("el precio del sangrado crece de forma exponencial", function()
		for _, case in { { 0, 600 }, { 1, 960 }, { 2, 1540 }, { 9, 41230 } } do
			expect(UpgradeStat.PriceAt(Weapon.GetUpgrade(gun, UpgradeType.Bleed), case[1])).toBe(case[2])
		end
	end)

	it("la mejora de sangrado cuesta en total unos ciento nueve mil", function()
		local sum = total(Weapon.GetUpgrade(gun, UpgradeType.Bleed))
		expect(sum >= 105000 and sum <= 113000).toBe(true)
	end)

	it("la mejora de sangrado es mucho más cara que la de daño", function()
		local bleed = total(Weapon.GetUpgrade(gun, UpgradeType.Bleed))
		local damage = total(Weapon.GetUpgrade(gun, UpgradeType.Damage))
		expect(bleed > damage * 10).toBe(true)
	end)

	it("las mejoras lineales conservan sus precios", function()
		local damage = Weapon.GetUpgrade(gun, UpgradeType.Damage)
		expect(UpgradeStat.PriceAt(damage, 0)).toBe(150)
		expect(UpgradeStat.PriceAt(damage, 3)).toBe(150 + 3 * 75)
	end)

	it("GetUpgrade devuelve una mejora distinta para cada tipo", function()
		local bleed = Weapon.GetUpgrade(gun, UpgradeType.Bleed)
		expect(Weapon.GetUpgrade(gun, UpgradeType.Damage)).never.toBe(bleed)
		expect(Weapon.GetUpgrade(gun, UpgradeType.FireRate)).never.toBe(bleed)
		expect(Weapon.GetUpgrade(gun, UpgradeType.Reload)).never.toBe(bleed)
	end)

	it("el bastón no aplica sangrado", function()
		local staff = GameData.New("StaffDefinition")
		expect(Weapon.AppliesBleed(staff)).toBe(false)
		expect(Weapon.BleedPerHitAt(staff, 5)).toBe(0)
	end)

	it("un arma sin sangrado base no sangra", function()
		gun.baseBleedPerHit = 0
		expect(Weapon.AppliesBleed(gun)).toBe(false)
		expect(Weapon.BleedPerHitAt(gun, 3)).toBe(0)
	end)
end)
