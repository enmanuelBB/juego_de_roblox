-- Valores de los assets reales, convertidos de Unity por tools/convertir_assets.py.
-- Traducido de SwordDefinitionTests.cs (asset y Guts), SoulRulesTests.cs (assets), PrestigeAssetTests.cs y
-- FrierenAssetTests.cs (Unity). Fuera, a propósito: los tests de FrierenAssetTests que miran el modelo y el Animator
-- (visual, se rehace en Roblox) y los que necesitan el árbol de habilidades o Progression (bloque 5).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local Data = ReplicatedStorage.Shared.Data
local GameData = require(Data.GameData)
local Weapon = require(Data.WeaponDefinition)
local Sword = require(Data.SwordDefinition)

describe("Espada", function()
	it("el asset existe, con los valores de diseño", function()
		local sword = GameData.Weapon("Espada")
		expect(sword).never.toBe(nil)
		expect(sword.id).toBe("Espada")
		expect(sword.range).toBeCloseTo(3, 4)
		expect(sword.arcDegrees).toBeCloseTo(120, 4)
		expect(sword.stunSeconds).toBeCloseTo(1.5, 4)
		expect(sword.attackAnimSpeed).toBeCloseTo(2.6, 4)
		expect(sword.isAutomatic).toBe(true)
		expect(Sword.StunChanceAt(sword, sword.reloadUpgrade.maxLevel)).toBeCloseTo(0.15, 4)
		expect(sword.stunChanceCap).toBeCloseTo(0.30, 4)
		expect(Weapon.FireRateAt(sword, 0)).toBeCloseTo(1.2, 4)
		expect(Weapon.FireRateAt(sword, sword.fireRateUpgrade.maxLevel)).toBeCloseTo(0.6, 4)
		expect(Weapon.DamageAt(sword, 0)).toBe(30)
		expect(sword.hitDelay > 0).toBe(true)
		-- El golpe debe caer antes del siguiente
		expect(sword.hitDelay < Weapon.FireRateAt(sword, sword.fireRateUpgrade.maxLevel)).toBe(true)
		expect(sword.furyMax).toBeCloseTo(100, 4)
		expect(sword.furyPerEnemyHit).toBeCloseTo(5, 4)
		expect(sword.furyMaxPerSwing).toBeCloseTo(20, 4)
		expect(sword.furyDamageMultiplier).toBeCloseTo(2, 4)
	end)

	it("el espadachín lleva la espada", function()
		local guts = GameData.Character("guts")
		expect(guts.startingWeapons).toEqual({ "Espada" })
	end)
end)

describe("Almas", function()
	it("el espadachín tiene los valores de diseño", function()
		local guts = GameData.Character("guts")
		expect(guts.soulHealFraction).toBeCloseTo(0.02, 4)
		expect(guts.soulBossMultiplier).toBeCloseTo(3, 4)
		expect(guts.soulLifetime).toBeCloseTo(10, 4)
		expect(guts.soulPickupRadius).toBeCloseTo(1.5, 4)
	end)

	it("los otros personajes no sueltan almas", function()
		expect(GameData.Character("alucard").soulHealFraction).toBeCloseTo(0, 4)
		expect(GameData.Character("maga").soulHealFraction).toBeCloseTo(0, 4)
	end)
end)

describe("Prestigio", function()
	it("tiene los tres nodos en orden, con costo creciente", function()
		local tree = GameData.Prestige("prestige_tree")
		expect(tree).never.toBe(nil)
		expect(#tree.nodes).toBe(3)
		local ids, costs = {}, {}
		for _, node in tree.nodes do
			table.insert(ids, node.id)
			table.insert(costs, node.cost)
			expect(node.displayName ~= nil and node.displayName ~= "").toBe(true)
			expect(node.description ~= nil and node.description ~= "").toBe(true)
		end
		expect(ids).toEqual({ "doble_filo", "maestria", "trascendencia" })
		expect(costs).toEqual({ 10, 40, 160 })
	end)
end)

describe("La maga", function()
	local maga = GameData.Character("maga")
	local function ability(index: number)
		return GameData.Ability(maga.abilities[index])
	end

	it("tiene tres habilidades, en el orden Q, E, F", function()
		expect(#maga.abilities).toBe(3)
		expect(ability(1).kind).toBe("ManaBeam")
		expect(ability(2).kind).toBe("FlowerField")
		expect(ability(3).kind).toBe("ManaPulse")
		for index = 1, 3 do
			expect(ability(index).abilityName ~= nil and ability(index).abilityName ~= "").toBe(true)
		end
	end)

	it("la Q y la definitiva tardan un momento en lanzarse, la definitiva un poco más", function()
		local beam, field, pulse = ability(1), ability(2), ability(3)
		expect(beam.castSeconds).toBeCloseTo(0.2, 4) -- la Q no sale al instante
		expect(pulse.castSeconds).toBeCloseTo(0.35, 4) -- la definitiva tarda un poco más que la Q
		expect(pulse.castSeconds > beam.castSeconds).toBe(true)
		expect(field.castSeconds).toBe(0) -- la E ya tiene su tiempo: el gesto se mantiene mientras se elige
	end)

	it("el campo de flores tiene los valores del diseño", function()
		local field = ability(2)
		expect(field.radius).toBeCloseTo(5, 4)
		expect(field.duration).toBeCloseTo(6, 4)
		expect(field.cooldown).toBeCloseTo(18, 4)
		expect(field.manaCost).toBeCloseTo(20, 4)
		expect(field.fieldHealFractionPerSecond).toBeCloseTo(0.03, 4)
		expect(field.fieldSlowFraction).toBeCloseTo(0.4, 4)
		expect(field.fieldPlaceRange).toBeCloseTo(25, 4)
		expect(field.cooldown > field.duration).toBe(true) -- el campo no puede pisarse a sí mismo
	end)

	it("el pulso de maná tiene los valores del diseño", function()
		local pulse = ability(3)
		expect(pulse.radius).toBeCloseTo(15, 4)
		expect(pulse.duration).toBeCloseTo(9, 4)
		expect(pulse.cooldown).toBeCloseTo(60, 4)
		expect(pulse.manaCost).toBeCloseTo(50, 4)
		expect(pulse.pulseStunSeconds).toBeCloseTo(1.5, 4)
		expect(pulse.pulseSlowFraction).toBeCloseTo(0.4, 4)
		expect(pulse.pulseCooldownBoost).toBeCloseTo(2, 4)
	end)

	it("el rayo cargado del bastón tiene los valores del diseño", function()
		local staff = GameData.Weapon("Baston")
		expect(staff.zoltraakDamage).toBe(45)
		expect(staff.zoltraakChargeSeconds).toBeCloseTo(1.2, 4)
		expect(staff.zoltraakMinDamageFraction).toBeCloseTo(0.4, 4)
		expect(staff.zoltraakMinRadius).toBeCloseTo(2.5, 4)
		expect(staff.zoltraakMaxRadius).toBeCloseTo(4, 4)
		expect(staff.zoltraakManaCost).toBeCloseTo(0, 4) -- no gasta maná
		expect(staff.zoltraakPause).toBeCloseTo(0.4, 4)
		expect(staff.zoltraakInstantPause).toBeCloseTo(0.35, 4)
	end)

	it("los números del rayo de maná siguen en el bastón", function()
		local staff = GameData.Weapon("Baston")
		expect(staff.abilityDamage).toBe(40)
		expect(staff.abilityManaCost).toBeCloseTo(25, 4)
		expect(staff.abilityCooldown).toBeCloseTo(4.5, 4)
	end)

	it("levita y los demás no", function()
		expect(maga.hoverHeight).toBeCloseTo(0.1, 4)
		expect(maga.hoverBob).toBeCloseTo(0.05, 4)
		expect(maga.hoverPeriod).toBeCloseTo(2.5, 4)
		-- El vampiro y el espadachín no traen este campo en su asset: vale el valor inicial de C# (0).
		expect(GameData.Character("alucard").hoverHeight).toBe(0)
		expect(GameData.Character("guts").hoverHeight).toBe(0)
	end)
end)
