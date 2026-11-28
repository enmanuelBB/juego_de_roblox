-- Traducido de Assets/Tests/EditMode/BossBalanceTests.cs (Unity), más los dos tests que necesitaban el árbol completo:
-- Dash_CooldownWithEverythingAtMax (GutsTreeAssetTests.cs) y Q_AtMaxBuild_RechargesIn3Seconds (FrierenAssetTests.cs).
--
-- Balance de los jefes contra una build MÁXIMA del vampiro (nivel 30: mejoras de dinero al tope, árbol completo, rango 5
-- en la Q). Con los primeros jefes un personaje en el máximo debe ganar con holgura, y más adentro de la partida los
-- jefes tienen que volver a pesar. Los números salen de los datos reales; el modelo es conservador: 6 clics por segundo
-- (la pistola es semiautomática) más la Q, sin contar sangrado, niebla ni definitiva.
-- OJO: esto mide las oleadas de Unity (vida lineal, WaveBuilder). Las de Roblox (D61, RoundPlanner) crecen de forma
-- exponencial; su balance se ajusta jugando.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local Shared = ReplicatedStorage.Shared
local GameData = require(Shared.Data.GameData)
local Weapon = require(Shared.Data.WeaponDefinition)
local Staff = require(Shared.Data.StaffDefinition)
local Ability = require(Shared.Data.AbilityDefinition)
local CombatMath = require(Shared.Rules.CombatMath)
local SkillTreeRules = require(Shared.Rules.SkillTreeRules)
local TreeBonuses = require(Shared.Rules.TreeBonuses)
local Progression = require(Shared.Rules.Progression)
local WaveBuilder = require(Shared.Rules.WaveBuilder)
local FrierenTreeMath = require(Shared.Rules.FrierenTreeMath)
local Mathf = require(Shared.Util.Mathf)

local CLICKS_PER_SECOND = 6

local function allNodes(tree): { string }
	local ids = {}
	for _, node in tree.nodes do
		table.insert(ids, node.id)
	end
	return ids
end

describe("Balance de jefes contra el vampiro al máximo (oleadas de Unity)", function()
	local alucard = GameData.Character("alucard")
	local waves = GameData.WaveSet("waves_default")
	local tree = GameData.SkillTree(alucard.skillTree)
	local gun = GameData.Weapon(alucard.startingWeapons[1])
	local max = CombatMath.MaxLevels(gun)
	local bonuses = SkillTreeRules.Compute(tree, allNodes(tree))

	local baseDamage = Weapon.DamageAt(gun, max[3])
	local bullet = math.max(baseDamage, Mathf.RoundToInt(baseDamage * TreeBonuses.DamageMultiplier(bonuses)))
	local bulletsPerSecond = math.min(CLICKS_PER_SECOND, 1 / Weapon.FireRateAt(gun, max[1]))
	local bullets = gun.barrels * gun.magazineSize
	local gunDps = bullets * bullet / (bullets / bulletsPerSecond + Weapon.ReloadTimeAt(gun, max[2]))
	local heavy = GameData.Ability(alucard.abilities[1])
	local perCast = (1 + bonuses.HeavyShotExtraBullets)
		* Ability.DamageFor(heavy, bullet, Progression.MaxNormalRank)
	local cooldown =
		math.max(1, Ability.CooldownAt(heavy, Progression.MaxNormalRank) - bonuses.HeavyShotCooldownReduction)
	local dps = gunDps + perCast / cooldown

	local function bossHealth(wave: number): number
		local boss = GameData.Enemy(WaveBuilder.BossFor(waves, wave) :: string)
		return boss.maxHealth * WaveBuilder.Build(waves, wave).HealthScale
	end

	-- Vida de toda la oleada: escolta normal + jefe.
	local function waveHealth(wave: number): number
		local plan = WaveBuilder.Build(waves, wave)
		local total = bossHealth(wave)
		for _, group in plan.Groups do
			total += group.Count * GameData.Enemy(group.Enemy :: string).maxHealth * plan.HealthScale
		end
		return total
	end

	it("en cada oleada de jefe, el jefe muere dentro de su tiempo límite", function()
		for _, case in { { 5, 4 }, { 10, 10 }, { 15, 15 }, { 20, 30 } } do
			local seconds = bossHealth(case[1]) / dps
			expect(`oleada {case[1]}: {seconds <= case[2]}`).toBe(`oleada {case[1]}: true`)
		end
	end)

	-- Los primeros jefes caen rápido con la build completa, pero más adentro la vida sigue creciendo (+15% por oleada).
	it("los jefes de oleadas avanzadas siguen tardando un rato", function()
		for _, case in { { 40, 8 }, { 60, 12 }, { 80, 15 } } do
			local seconds = bossHealth(case[1]) / dps
			expect(`oleada {case[1]}: {seconds >= case[2]}`).toBe(`oleada {case[1]}: true`)
		end
	end)

	it("una oleada de jefe entera se limpia antes de que llegue a la base", function()
		-- Estimación gruesa: la oleada sale en manadas durante ~30 s y tarda ~30 s en llegar; 50 s para limpiarla.
		for _, wave in { 5, 10, 15, 20 } do
			local seconds = waveHealth(wave) / dps
			expect(`oleada {wave}: {seconds <= 50}`).toBe(`oleada {wave}: true`)
		end
	end)
end)

describe("Enfriamientos con todo al máximo", function()
	-- Pedido del usuario (2026-10-17): la E del espadachín ya no casi infinita: 6 s con el rango 5 y Recarga veloz I y II.
	it("la E del espadachín baja a seis segundos", function()
		local dash = GameData.Ability("Embestida")
		local tree = GameData.SkillTree("guts_tree")
		local treeReduction = 0
		for _, node in tree.nodes do
			for _, effect in node.effects do
				if effect.type == "DashCooldown" then
					treeReduction += effect.value
				end
			end
		end
		expect(treeReduction).toBeCloseTo(2, 4)
		expect(Ability.CooldownAt(dash, 1)).toBeCloseTo(9.6, 4)
		expect(Ability.CooldownAt(dash, Progression.MaxNormalRank) - treeReduction).toBeCloseTo(6, 4)
	end)

	-- Pedido del usuario (2026-10-07): al máximo la Q de la maga se recargaba en 1 s, más rápido que el rayo cargado.
	-- Con la tienda y el árbol completos debe tardar 3 s: más del doble que un rayo cargado a carga completa.
	it("la Q de la maga tarda tres segundos, más del doble que el rayo cargado", function()
		local staff = GameData.Weapon("Baston")
		local tree = GameData.SkillTree(GameData.Character("maga").skillTree)
		local bonuses = SkillTreeRules.Compute(tree, allNodes(tree))
		local manaLevel = CombatMath.MaxLevels(staff)[2]
		local shop = Staff.AbilityCooldownAt(staff, manaLevel)
		local beam = math.max(1, shop - bonuses.BeamCooldownReduction) -- igual que el cálculo del juego
		local charged = FrierenTreeMath.ChargeSeconds(
			staff.zoltraakChargeSeconds,
			bonuses.ZoltraakChargeReduction
		) + staff.zoltraakPause
		expect(shop).toBeCloseTo(3.5, 4) -- con la tienda al máximo
		expect(beam).toBeCloseTo(3, 4) -- con la tienda y el árbol al máximo
		expect(beam > 2 * charged).toBe(true)
	end)
end)
