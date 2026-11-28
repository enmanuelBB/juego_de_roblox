-- Los árboles reales (convertidos de Unity), para que un error de edición no llegue a la partida.
-- Traducido de SkillTreeAssetTests.cs (vampiro), GutsTreeAssetTests.cs (espadachín) y FrierenTreeAssetTests.cs (maga).
-- Fuera, a propósito: Dash_CooldownWithEverythingAtMax (necesita Progression: va con el bloque 5c) y
-- SkillTreeLayoutTests.cs (espacios en píxeles de la vista del árbol: va con la UI).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local Data = ReplicatedStorage.Shared.Data
local GameData = require(Data.GameData)
local Sword = require(Data.SwordDefinition)
local Ability = require(Data.AbilityDefinition)
local SkillTreeRules = require(ReplicatedStorage.Shared.Rules.SkillTreeRules)

local find = SkillTreeRules.Find

local function hasGroup(node): boolean
	return node.choiceGroup ~= nil and node.choiceGroup ~= ""
end

local function ids(tree): { string }
	local list = {}
	for _, node in tree.nodes do
		table.insert(list, node.id)
	end
	return list
end

local function effectsOf(tree): { any }
	local list = {}
	for _, node in tree.nodes do
		for _, effect in node.effects or {} do
			table.insert(list, effect)
		end
	end
	return list
end

local function sumOf(tree, kind: string): number
	local sum = 0
	for _, effect in effectsOf(tree) do
		if effect.type == kind then
			sum += effect.value
		end
	end
	return sum
end

local function groupsOf(tree): { [string]: { any } }
	local groups = {}
	for _, node in tree.nodes do
		if hasGroup(node) then
			groups[node.choiceGroup] = groups[node.choiceGroup] or {}
			table.insert(groups[node.choiceGroup], node)
		end
	end
	return groups
end

local function effectOf(node, kind: string): any
	for _, effect in node.effects or {} do
		if effect.type == kind then
			return effect
		end
	end
	return nil
end

-- Lo que vale para los tres árboles: ids únicos, conexiones válidas, una sola raíz ("core") desde la que se llega a
-- todo, y cada nodo con nombre, descripción, efecto con valor y costo de al menos 1.
local function checkStructure(tree)
	local seen = {}
	for _, node in tree.nodes do
		expect(node.id ~= nil and node.id ~= "").toBe(true)
		expect(seen[node.id]).toBe(nil) -- id repetido
		seen[node.id] = true
		expect(node.displayName ~= nil and node.displayName ~= "").toBe(true)
		expect(node.description ~= nil and node.description ~= "").toBe(true)
		expect(#(node.effects or {}) > 0).toBe(true)
		expect(node.cost >= 1).toBe(true)
		for _, effect in node.effects do
			expect(effect.value > 0).toBe(true)
		end
		for _, neighbour in node.connections or {} do
			expect(find(tree, neighbour)).never.toBe(nil)
		end
	end

	local roots = {}
	for _, node in tree.nodes do
		if node.isRoot then
			table.insert(roots, node.id)
		end
	end
	expect(roots).toEqual({ "core" })

	local owned, grew = {}, true
	while grew do
		grew = false
		for _, node in tree.nodes do
			if not table.find(owned, node.id) and SkillTreeRules.IsUnlocked(tree, node, owned) then
				table.insert(owned, node.id)
				grew = true
			end
		end
	end
	expect(#owned).toBe(#tree.nodes) -- todos alcanzables
end

local function expectUsesEvery(tree, kinds: { string })
	local present = {}
	for _, effect in effectsOf(tree) do
		present[effect.type] = true
	end
	for _, kind in kinds do
		expect(`{kind}: {present[kind] == true}`).toBe(`{kind}: true`)
	end
end

describe("Árbol del vampiro", function()
	local tree = GameData.SkillTree("alucard_tree")

	it("existe y el vampiro lo usa", function()
		expect(tree).never.toBe(nil)
		expect(GameData.Character("alucard").skillTree).toBe("alucard_tree")
	end)

	it("tiene una estructura válida", function()
		checkStructure(tree)
	end)

	it("conserva los ids que pueden estar en partidas guardadas, y tiene los nuevos", function()
		local expected = {
			"core",
			"v1",
			"v2",
			"v3",
			"v4",
			"s1",
			"s2",
			"s3",
			"s4",
			"d1",
			"d2",
			"d3",
			"d4",
			"d5",
			"q1",
			"q2",
			"q3",
			"q4",
			"q5",
			"q6",
			"q7",
			"e1",
			"e2",
			"e3",
			"e4",
			"e5",
			"e6",
			"e7",
			"e8",
			"f1",
			"f2",
			"f3",
			"f4",
			"f5",
			"f6",
			"v5",
			"p1",
			"p2",
			"p3",
			"p4",
			"p5",
			"po1",
			"po2",
			"po3",
			"qo1",
			"qo2",
			"qo3",
			"b1",
			"b2",
			"b3",
			"b4",
			"b5",
			"bo1",
			"bo2",
			"bo3",
			"eo1",
			"eo2",
			"eo3",
			"fo1",
			"fo2",
			"fo3",
		}
		for _, id in expected do
			expect(`{id}: {find(tree, id) ~= nil}`).toBe(`{id}: true`)
		end
	end)

	it("tiene 61 nodos", function()
		expect(#tree.nodes).toBe(61)
	end)

	it("tiene cinco grupos de tres, con el mismo costo y sin nodos partidos", function()
		local groups = groupsOf(tree)
		local names = {}
		for name, members in groups do
			table.insert(names, name)
			expect(#members).toBe(3)
			for _, member in members do
				expect(member.cost).toBe(members[1].cost)
				expect(member.half == nil or member.half == "None").toBe(true)
			end
		end
		table.sort(names)
		expect(names).toEqual({ "e", "f", "pistolas", "q", "sangrado" })
	end)

	it("una opción por grupo cuesta 236 en total", function()
		local total, seen = 0, {}
		for _, node in tree.nodes do
			if not hasGroup(node) then
				total += node.cost
			elseif not seen[node.choiceGroup] then
				seen[node.choiceGroup] = true
				total += node.cost
			end
		end
		expect(total).toBe(236)
	end)

	it("los nodos del tronco de la Q ya no dan cargas, dan daño", function()
		for _, id in { "q2", "q3", "q5" } do
			local node = find(tree, id)
			expect(effectOf(node, "HeavyShotExtraCharges")).toBe(nil)
			expect(effectOf(node, "HeavyShotDamagePercent")).never.toBe(nil)
		end
	end)

	it("solo Cargador da cargas, y da dos", function()
		local givers = {}
		for _, node in tree.nodes do
			if effectOf(node, "HeavyShotExtraCharges") then
				table.insert(givers, node.id)
			end
		end
		expect(givers).toEqual({ "qo3" })
		expect(effectOf(find(tree, "qo3"), "HeavyShotExtraCharges").value).toBeCloseTo(2, 4)
	end)

	it("Segundo aliento es un nodo suelto al final de Vitalidad", function()
		local node = find(tree, "v5")
		expect(hasGroup(node)).toBe(false)
		expect(node.cost).toBe(10)
		expect(table.find(node.connections, "v4")).never.toBe(nil)
		expect(effectOf(node, "SecondWind").value).toBeCloseTo(0.3, 4)
	end)

	it("usa todos los efectos del vampiro", function()
		expectUsesEvery(tree, {
			"MaxHealth",
			"MoveSpeedPercent",
			"DamagePercent",
			"HeavyShotExtraBullets",
			"HeavyShotExtraCharges",
			"HeavyShotCooldown",
			"MistBleedOnPass",
			"MistSlow",
			"MistDuration",
			"MistCooldown",
			"UltDuration",
			"UltCooldown",
			"UltLifeSteal",
			"FireRatePercent",
			"MagazineExtra",
			"ReloadPercent",
			"SilverBullets",
			"Ricochet",
			"RapidFire",
			"HeavyShotDamagePercent",
			"HeavyShotExplosive",
			"HeavyShotExecute",
			"BleedCap",
			"BleedDamageFraction",
			"BleedPerHit",
			"Hemorrhage",
			"Contagion",
			"BleedFeast",
			"MistTrail",
			"MistAmbush",
			"MistBats",
			"UltKillCooldown",
			"UltRiverTide",
			"UltBleedHaste",
			"SecondWind",
		})
	end)

	it("una compra vieja que quedó desconectada se detecta y el reinicio devuelve todo", function()
		-- Antes q4 colgaba de v2: se podía tener sin q1. En el árbol nuevo q4 cuelga de q1.
		local save = { skillPoints = 0, skillNodes = { "core", "v1", "v2", "q4" } }
		expect(SkillTreeRules.AllConnected(tree, save.skillNodes)).toBe(false)
		expect(SkillTreeRules.Reset(tree, save)).toBe(1 + 1 + 2 + 3)
		expect(save.skillPoints).toBe(7)
		expect(#save.skillNodes).toBe(0)
	end)

	it("una compra vieja conectada sigue conectada", function()
		local owned = { "core", "q1", "q2", "q3", "e1", "e2", "f1", "f2" }
		expect(SkillTreeRules.AllConnected(tree, owned)).toBe(true)
	end)
end)

describe("Árbol del espadachín", function()
	local tree = GameData.SkillTree("guts_tree")
	-- Cada grupo "elige 1" y el nodo del que cuelga.
	local GROUP_PARENTS =
		{ espada = "k4", impacto = "i5", furia = "r2", almas = "a2", q = "q6", e = "e3", f = "f5" }

	it("existe y el espadachín lo usa", function()
		expect(tree).never.toBe(nil)
		expect(GameData.Character("guts").skillTree).toBe("guts_tree")
	end)

	it("tiene 68 nodos y una estructura válida", function()
		expect(#tree.nodes).toBe(68)
		checkStructure(tree)
	end)

	it("conserva los ids que pueden estar en partidas guardadas", function()
		local saved = {
			"core",
			"v1",
			"v2",
			"v3",
			"v4",
			"s1",
			"s2",
			"s3",
			"d1",
			"d2",
			"d3",
			"i1",
			"i2",
			"i3",
			"i4",
			"i5",
			"ve1",
			"ve2",
			"a1",
			"a2",
			"r1",
			"r2",
			"q1",
			"q2",
			"q3",
			"q4",
			"q5",
			"q6",
			"e1",
			"e2",
			"e3",
			"e4",
			"e5",
			"e6",
			"f1",
			"f2",
			"f3",
			"f4",
			"f5",
		}
		for _, id in saved do
			expect(`{id}: {find(tree, id) ~= nil}`).toBe(`{id}: true`)
		end
	end)

	it("tiene siete grupos de tres y nada cuelga de sus opciones", function()
		local groups = groupsOf(tree)
		local count = 0
		for name, members in groups do
			count += 1
			local parent = GROUP_PARENTS[name]
			expect(parent).never.toBe(nil)
			expect(#members).toBe(3)
			for _, option in members do
				expect(option.connections).toEqual({ parent }) -- solo cuelga del nodo padre
				for _, other in tree.nodes do
					if other.id ~= parent and other.id ~= option.id then
						expect(table.find(other.connections or {}, option.id)).toBe(nil)
					end
				end
			end
		end
		expect(count).toBe(7)
	end)

	it("cuesta 252 con una opción por grupo", function()
		local total = 0
		for _, node in tree.nodes do
			if not hasGroup(node) then
				total += node.cost
			end
		end
		for _, members in groupsOf(tree) do
			local most = 0
			for _, member in members do
				most = math.max(most, member.cost)
			end
			total += most
		end
		expect(total).toBe(252)
	end)

	it("los nodos de aturdir suman exactamente un quince por ciento", function()
		local sum = sumOf(tree, "StunChance")
		expect(sum).toBeCloseTo(0.15, 4)
		local sword = GameData.Weapon("Espada")
		-- tienda al máximo + árbol completo = 30%
		expect(Sword.StunChanceAt(sword, sword.reloadUpgrade.maxLevel, sum)).toBeCloseTo(0.30, 4)
	end)

	it("la E dispara dos como mucho, y e3 es el Cañón pesado", function()
		expect(sumOf(tree, "DashExtraShots")).toBeCloseTo(1, 4) -- solo e2 da el 2.º proyectil
		expect(sumOf(tree, "DashExtraCharges")).toBeCloseTo(1, 4)
		local e3 = find(tree, "e3")
		expect(effectOf(e3, "DashExtraShots")).toBe(nil)
		expect(effectOf(e3, "DashShotDamagePercent").value).toBeCloseTo(0.2, 4)
	end)

	it("usa todos los efectos del espadachín", function()
		expectUsesEvery(tree, {
			"StunChance",
			"StunnedDamagePercent",
			"FuryGainPercent",
			"SoulHealBonus",
			"FlameBurnSeconds",
			"FlameCone",
			"FlameBurnDamagePercent",
			"FlameRange",
			"DashExtraCharges",
			"DashExtraShots",
			"DashDistance",
			"DashCooldown",
			"BerserkDamage",
			"BerserkDamageTaken",
			"RoarStun",
			"RoarRadius",
			"SwordArc",
			"SwordRange",
			"SwordWhirl",
			"SwordHeavy",
			"SwordMomentum",
			"StunSpread",
			"StunExecute",
			"StunDuration",
			"FuryEmpower",
			"FuryUnleashed",
			"FuryEcho",
			"SoulPickupRadius",
			"SoulLifetime",
			"SoulFury",
			"SoulBurst",
			"SoulMagnet",
			"FlameGround",
			"FlameSpread",
			"FlameExtraCharges",
			"DashShotDamagePercent",
			"DashExplosive",
			"DashHunter",
			"DashPierce",
			"BerserkLowLife",
			"BerserkSoulHeal",
			"BerserkFinalRoar",
			"LastStand",
		})
	end)

	it("nada baja el drenaje de la armadura ni su enfriamiento", function()
		for _, effect in effectsOf(tree) do
			expect(effect.type:lower():find("drain")).toBe(nil)
			expect(effect.type).never.toBe("UltCooldown")
		end
		local armor = GameData.Ability("Armadura")
		expect(Ability.BerserkDrainAt(armor, 1)).toBeCloseTo(Ability.BerserkDrainAt(armor, 3), 6)
	end)

	it("v5 es Lucha sin fin", function()
		local v5 = find(tree, "v5")
		expect(v5.cost).toBe(10)
		expect(table.find(v5.connections, "v4")).never.toBe(nil)
		expect(effectOf(v5, "LastStand").value).toBeCloseTo(0.25, 4)
	end)

	-- El guardado del usuario (2026-10-17): el espadachín con los 39 nodos viejos. Sigue conectado y la E queda en 2.
	it("el guardado del usuario sigue conectado y da dos proyectiles", function()
		local owned = {
			"core",
			"d1",
			"d2",
			"d3",
			"f1",
			"f2",
			"f3",
			"f4",
			"f5",
			"s1",
			"e1",
			"s2",
			"s3",
			"e2",
			"e3",
			"e4",
			"e5",
			"e6",
			"i1",
			"i3",
			"r1",
			"r2",
			"i5",
			"i2",
			"ve1",
			"i4",
			"ve2",
			"a1",
			"v1",
			"q1",
			"a2",
			"q2",
			"v2",
			"v3",
			"v4",
			"q3",
			"q4",
			"q5",
			"q6",
		}
		expect(SkillTreeRules.AllConnected(tree, owned)).toBe(true)
		expect(SkillTreeRules.Compute(tree, owned).DashExtraShots).toBe(1)
	end)

	-- Con Trascendencia (prestigio 3) se tienen las 21 opciones a la vez y cuentan todas.
	it("con prestigio tres cuentan todas las opciones de todos los grupos", function()
		local everything = ids(tree)
		local b = SkillTreeRules.Compute(tree, everything, 3)
		expect(b.SwordWhirlEvery).toBe(4)
		expect(b.FlameExtraCharges).toBe(1)
		for _, field in
			{
				"SwordHeavyBonus",
				"SwordMomentumPerEnemy",
				"StunSpreadRadius",
				"StunExecuteThreshold",
				"StunDurationBonus",
				"FuryEmpowerMultiplier",
				"FuryUnleashedRange",
				"FuryEchoRefill",
				"SoulFury",
				"SoulBurstMultiplier",
				"SoulMagnetRadius",
				"FlameGroundSeconds",
				"FlameSpreadRadius",
				"DashExplosiveFraction",
				"DashHunterFraction",
				"DashPierceStep",
				"BerserkLowLifeBonus",
				"BerserkSoulHealMultiplier",
				"BerserkFinalRoarMultiplier",
			}
		do
			expect(`{field}: {b[field] > 0}`).toBe(`{field}: true`)
		end
		-- Sin prestigio, de cada grupo cuenta solo la primera opción comprada.
		local none = SkillTreeRules.Compute(tree, everything, 0)
		expect(none.SwordHeavyBonus).toBeCloseTo(0, 4)
		expect(none.DashPierceStep).toBeCloseTo(0, 4)
	end)

	it("una compra vieja que quedó desconectada se reinicia", function()
		-- Antes r1 colgaba de i1; ahora cuelga de s2.
		local save = { skillPoints = 0, skillNodes = { "core", "i1", "r1" } }
		expect(SkillTreeRules.AllConnected(tree, save.skillNodes)).toBe(false)
		expect(SkillTreeRules.Reset(tree, save)).toBe(1 + 2 + 4)
	end)
end)

describe("Árbol de la maga", function()
	local tree = GameData.SkillTree("frieren_tree")

	it("existe y la maga lo usa", function()
		expect(tree).never.toBe(nil)
		expect(GameData.Character("maga").skillTree).toBe("frieren_tree")
	end)

	it("tiene 56 nodos y una estructura válida", function()
		expect(#tree.nodes).toBe(56)
		checkStructure(tree)
		expect(SkillTreeRules.AllConnected(tree, ids(tree))).toBe(true)
	end)

	it("los grupos tienen sus opciones y nada depende de ellas", function()
		for _, case in { { "zoltraak", 3 }, { "mana", 3 }, { "rayo", 3 }, { "pulso", 4 } } do
			local members = groupsOf(tree)[case[1]]
			expect(#members).toBe(case[2])
			for _, member in members do
				expect(member.half == nil or member.half == "None").toBe(true)
				expect(#member.connections).toBe(1) -- cuelga de un solo nodo
				expect(member.connections[1]).toBe(members[1].connections[1]) -- todas del mismo
				for _, other in tree.nodes do
					if other ~= member then
						expect(table.find(other.connections or {}, member.id)).toBe(nil)
					end
				end
			end
		end
	end)

	it("los nodos partidos tienen una mitad izquierda y una derecha en el mismo cuadrado", function()
		for _, case in { { "flor1", 2 }, { "flor2", 3 }, { "flor3", 4 }, { "flor4", 5 } } do
			local halves = groupsOf(tree)[case[1]]
			expect(#halves).toBe(2)
			local left = if halves[1].half == "Left" then halves[1] else halves[2]
			local right = if halves[1].half == "Right" then halves[1] else halves[2]
			expect(left.half).toBe("Left")
			expect(right.half).toBe("Right")
			expect(left.position.x).toBe(right.position.x)
			expect(left.position.y).toBe(right.position.y)
			expect(left.cost).toBe(case[2])
			expect(right.cost).toBe(case[2])
			expect(left.effects[1].type).toBe("FieldHeal")
			expect(right.effects[1].type).toBe("FieldSlow")
		end
	end)

	it("una opción por grupo cuesta 151", function()
		local total, seen = 0, {}
		for _, node in tree.nodes do
			if not hasGroup(node) or not seen[node.choiceGroup] then
				if hasGroup(node) then
					seen[node.choiceGroup] = true
				end
				total += node.cost
			end
		end
		expect(total).toBe(151)
	end)

	it("el árbol completo llega a los topes del diseño", function()
		-- Una opción por grupo (las de cura en la E): cura 3% + 4% = 7%; con las de freno: 40% + 40% = 80% (el tope).
		local heal, slow, seen = {}, {}, {}
		for _, node in tree.nodes do
			if node.half == "Left" then
				table.insert(heal, node.id)
			elseif node.half == "Right" then
				table.insert(slow, node.id)
			elseif not hasGroup(node) or not seen[node.choiceGroup] then
				if hasGroup(node) then
					seen[node.choiceGroup] = true
				end
				table.insert(heal, node.id)
				table.insert(slow, node.id)
			end
		end
		local withHeal = SkillTreeRules.Compute(tree, heal)
		local withSlow = SkillTreeRules.Compute(tree, slow)
		expect(withHeal.FieldHealBonus).toBeCloseTo(0.04, 4)
		expect(withSlow.FieldSlowBonus).toBeCloseTo(0.4, 4)
		expect(withHeal.ZoltraakChargeReduction).toBeCloseTo(0.3, 4)
		expect(withHeal.ManaMaxBonus).toBeCloseTo(40, 4)
		expect(withHeal.PulseCooldownReduction).toBeCloseTo(16, 4)
		expect(withHeal.DamagePercent).toBeCloseTo(0.15, 4) -- 5 + 3 + 3 + 4
	end)
end)
