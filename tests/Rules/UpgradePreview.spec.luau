-- Lo que muestra el menú de la estación de mejoras: qué mejoras tiene cada arma, su precio y el stat antes y después.
-- Sigue a UpgradeMenuUI.cs (Refresh, UpgradeLabel, StunLabel, BleedLabel) y WeaponState.cs (Unity). Números de los
-- assets: Pistola cadencia 0,2 s (-0,02), recarga 1,5 s (-0,15), daño 10 (+3), sangrado 1 (+1); Espada aturdir +3%;
-- Bastón maná 4/s.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local Shared = ReplicatedStorage.Shared
local UpgradePreview = require(Shared.Rules.UpgradePreview)
local GameData = require(Shared.Data.GameData)
local UpgradeStat = require(Shared.Data.UpgradeStat)

local pistol = GameData.Weapon("Pistola")
local sword = GameData.Weapon("Espada")
local staff = GameData.Weapon("Baston")

describe("UpgradePreview", function()
	it("la pistola tiene las cuatro mejoras y la espada y el bastón no tienen sangrado", function()
		expect(UpgradePreview.Kinds(pistol)).toEqual({ "FireRate", "Reload", "Damage", "Bleed" })
		expect(UpgradePreview.Kinds(sword)).toEqual({ "FireRate", "Reload", "Damage" })
		expect(UpgradePreview.Kinds(staff)).toEqual({ "FireRate", "Reload", "Damage" })
	end)

	it("el precio es el del asset para el nivel actual", function()
		local damage = UpgradePreview.Of(pistol, "Damage", 0)
		expect(damage.Price).toBe(UpgradeStat.PriceAt(pistol.damageUpgrade, 0))
		expect(damage.Level).toBe(0)
		expect(damage.Max).toBe(pistol.damageUpgrade.maxLevel)
		expect(UpgradePreview.Of(pistol, "Damage", 3).Price).toBe(
			UpgradeStat.PriceAt(pistol.damageUpgrade, 3)
		)
	end)

	it("muestra el stat de ahora y el del siguiente nivel", function()
		local fire = UpgradePreview.Of(pistol, "FireRate", 0)
		expect(fire.Label).toBe("Cadencia")
		expect(fire.Now).toBe("0,20 s")
		expect(fire.Next).toBe("0,18 s")
		local reload = UpgradePreview.Of(pistol, "Reload", 0)
		expect(reload.Now).toBe("1,50 s")
		expect(reload.Next).toBe("1,35 s")
		local damage = UpgradePreview.Of(pistol, "Damage", 0)
		expect(damage.Now).toBe("10")
		expect(damage.Next).toBe("13")
		local bleed = UpgradePreview.Of(pistol, "Bleed", 0)
		expect(bleed.Now).toBe("1 pila")
		expect(bleed.Next).toBe("2 pilas")
	end)

	it("la espada mejora el aturdimiento en porcentaje", function()
		local stun = UpgradePreview.Of(sword, "Reload", 0)
		expect(stun.Label).toBe("Aturdir")
		expect(stun.Now).toBe("0%")
		expect(stun.Next).toBe("3%")
	end)

	it("el bastón mejora el maná por segundo y el poder", function()
		local mana = UpgradePreview.Of(staff, "Reload", 0)
		expect(mana.Label).toBe("Maná")
		expect(mana.Now).toBe("4/s")
		local power = UpgradePreview.Of(staff, "Damage", 0)
		expect(power.Label).toBe("Poder")
		expect(power.Now).toBe("8")
	end)

	it("en el tope no hay precio ni siguiente nivel", function()
		local max = pistol.damageUpgrade.maxLevel
		local top = UpgradePreview.Of(pistol, "Damage", max)
		expect(top.Price).toBe(nil)
		expect(top.Next).toBe(nil)
		expect(top.Level).toBe(max)
	end)
end)
