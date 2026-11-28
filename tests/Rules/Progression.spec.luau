-- Traducido de Assets/Tests/EditMode/ProgressionTests.cs (Unity). Fuera: los 3 del guardado (Parse_V2, JSON,
-- Validate), que van con el bloque 6. Las casillas de habilidad van de 1 (Q) a 3 (F); en C#, de 0 a 2.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local Shared = ReplicatedStorage.Shared
local Progression = require(Shared.Rules.Progression)
local BleedStacks = require(Shared.Rules.BleedStacks)
local GameData = require(Shared.Data.GameData)
local Ability = require(Shared.Data.AbilityDefinition)

-- Un personaje nuevo, como CharacterSave en Unity.
local function newCharacter()
	return { id = "test", level = 1, xp = 0, bleedLevel = 1, abilityRanks = { 0, 0, 0 } }
end

local function newAbility(kind: string)
	return GameData.New("AbilityDefinition", { kind = kind })
end

describe("Progression: experiencia y nivel", function()
	it("la experiencia para subir es 100 por nivel a la 1,5", function()
		for _, case in { { 1, 100 }, { 2, 283 }, { 3, 520 }, { 4, 800 }, { 5, 1118 } } do
			expect(Progression.XpForNextLevel(case[1])).toBe(case[2])
		end
	end)

	it("bajo el umbral no sube de nivel", function()
		local c = newCharacter()
		expect(Progression.AddXp(c, 60)).toBe(0)
		expect(c.level).toBe(1)
		expect(c.xp).toBe(60)
	end)

	it("al cruzar el umbral sube y guarda lo que sobra", function()
		local c = newCharacter()
		expect(Progression.AddXp(c, 130)).toBe(1)
		expect(c.level).toBe(2)
		expect(c.xp).toBe(30)
	end)

	it("mucha experiencia sube varias veces", function()
		local c = newCharacter()
		-- 100 + 283 + 520 = 903 para llegar al nivel 4.
		expect(Progression.AddXp(c, 903 + 10)).toBe(3)
		expect(c.level).toBe(4)
		expect(c.xp).toBe(10)
	end)

	it("en el nivel máximo no hace nada", function()
		local c = newCharacter()
		c.level = Progression.MaxLevel
		expect(Progression.AddXp(c, 99999)).toBe(0)
		expect(c.level).toBe(Progression.MaxLevel)
		expect(c.xp).toBe(0)
	end)

	it("al llegar al nivel máximo se detiene y borra la experiencia", function()
		local c = newCharacter()
		c.level = Progression.MaxLevel - 1
		Progression.AddXp(c, 999999)
		expect(c.level).toBe(Progression.MaxLevel)
		expect(c.xp).toBe(0)
	end)

	it("cero o negativo se ignora", function()
		local c = newCharacter()
		expect(Progression.AddXp(c, 0)).toBe(0)
		expect(Progression.AddXp(c, -50)).toBe(0)
		expect(c.xp).toBe(0)
	end)

	it("el bono por oleada crece con la oleada", function()
		expect(Progression.WaveBonusXp(5) > Progression.WaveBonusXp(1)).toBe(true)
		expect(Progression.WaveBonusXp(1) > 0).toBe(true)
	end)
end)

describe("Progression: puntos", function()
	it("un punto por nivel", function()
		local c = newCharacter()
		expect(Progression.PointsAvailable(c)).toBe(1)
		c.level = 7
		expect(Progression.PointsAvailable(c)).toBe(7)
	end)

	it("resta los rangos de habilidad y los niveles de sangrado", function()
		local c = newCharacter()
		c.level = 10
		c.abilityRanks = { 2, 1, 0 }
		c.bleedLevel = 3 -- 2 puntos sobre el nivel 1, que es gratis
		expect(Progression.SpentPoints(c)).toBe(5)
		expect(Progression.PointsAvailable(c)).toBe(5)
	end)
end)

describe("Progression: rangos de habilidad", function()
	it("las normales tienen tope de la mitad del nivel, hacia arriba", function()
		for _, case in { { 1, 1 }, { 2, 1 }, { 3, 2 }, { 4, 2 }, { 9, 5 }, { 30, 5 } } do
			expect(Progression.RankCapForLevel("HeavyShot", case[1])).toBe(case[2])
			expect(Progression.RankCapForLevel("Mist", case[1])).toBe(case[2])
		end
	end)

	it("la definitiva se desbloquea en los niveles 6, 12 y 18 (también la armadura)", function()
		local cases = { { 1, 0 }, { 5, 0 }, { 6, 1 }, { 11, 1 }, { 12, 2 }, { 17, 2 }, { 18, 3 }, { 30, 3 } }
		for _, case in cases do
			expect(Progression.RankCapForLevel("Ultimate", case[1])).toBe(case[2])
			expect(Progression.RankCapForLevel("Berserk", case[1])).toBe(case[2])
		end
	end)

	it("con punto y nivel, sube el rango", function()
		local c = newCharacter()
		expect(Progression.TryUpgradeAbility(c, 1, "HeavyShot")).toBe(true)
		expect(c.abilityRanks[1]).toBe(1)
		expect(Progression.PointsAvailable(c)).toBe(0)
	end)

	it("sin puntos está bloqueado", function()
		local c = newCharacter()
		Progression.TryUpgradeAbility(c, 1, "HeavyShot")
		expect(Progression.CanUpgradeAbility(c, 2, "Mist")).toBe("NoPoints")
		expect(Progression.TryUpgradeAbility(c, 2, "Mist")).toBe(false)
		expect(c.abilityRanks[2]).toBe(0)
	end)

	it("un rango sobre el tope del nivel está bloqueado", function()
		local c = newCharacter()
		c.level = 2 -- 2 puntos, pero el tope de rango es 1
		Progression.TryUpgradeAbility(c, 1, "HeavyShot")
		expect(Progression.CanUpgradeAbility(c, 1, "HeavyShot")).toBe("LevelTooLow")
		expect(Progression.TryUpgradeAbility(c, 1, "HeavyShot")).toBe(false)
	end)

	it("la definitiva necesita nivel 6", function()
		local c = newCharacter()
		c.level = 5
		expect(Progression.CanUpgradeAbility(c, 3, "Ultimate")).toBe("LevelTooLow")
		c.level = 6
		expect(Progression.CanUpgradeAbility(c, 3, "Ultimate")).toBe("None")
	end)

	it("las definitivas tienen tres rangos y las demás cinco", function()
		local cases = {
			{ "Ultimate", 3 },
			{ "Berserk", 3 },
			{ "HeavyShot", 5 },
			{ "Mist", 5 },
			{ "FlameBurst", 5 },
			{ "Dash", 5 },
		}
		for _, case in cases do
			expect(Progression.MaxRank(case[1])).toBe(case[2])
		end
	end)

	it("la armadura en rango tres está en el máximo", function()
		local c = newCharacter()
		c.level = Progression.MaxLevel
		c.abilityRanks = { 0, 0, 3 }
		expect(Progression.CanUpgradeAbility(c, 3, "Berserk")).toBe("MaxRank")
	end)

	it("ClampAbilityRanks baja una definitiva a su máximo y avisa", function()
		local character =
			{ abilities = { newAbility("FlameBurst"), newAbility("Dash"), newAbility("Berserk") } }
		local c = newCharacter()
		c.abilityRanks = { 5, 5, 5 } -- la armadura llegó a un rango que no existe
		expect(Progression.ClampAbilityRanks(c, character)).toBe(true)
		expect(c.abilityRanks).toEqual({ 5, 5, 3 })
		expect(Progression.ClampAbilityRanks(c, character)).toBe(false) -- la segunda vez no cambia nada
	end)

	it("ClampAbilityRanks ignora las casillas sin habilidad", function()
		local character = { abilities = { newAbility("FlameBurst") } } -- solo la casilla 1
		local c = newCharacter()
		c.abilityRanks = { 4, 5, 5 }
		expect(Progression.ClampAbilityRanks(c, character)).toBe(false)
		expect(c.abilityRanks).toEqual({ 4, 5, 5 })
	end)

	it("ClampAbilityRanks sin personaje o sin habilidades no rompe", function()
		local c = newCharacter()
		c.abilityRanks = { 5, 5, 5 }
		expect(Progression.ClampAbilityRanks(c, nil)).toBe(false)
		expect(Progression.ClampAbilityRanks(c, { abilities = nil })).toBe(false)
	end)

	it("en el rango máximo está bloqueado", function()
		local c = newCharacter()
		c.level = Progression.MaxLevel
		c.abilityRanks = { 5, 0, 3 }
		expect(Progression.CanUpgradeAbility(c, 1, "HeavyShot")).toBe("MaxRank")
		expect(Progression.CanUpgradeAbility(c, 3, "Ultimate")).toBe("MaxRank")
	end)

	it("el nivel requerido coincide con los topes", function()
		expect(Progression.LevelRequiredForRank("Mist", 1)).toBe(1)
		expect(Progression.LevelRequiredForRank("Mist", 2)).toBe(3)
		expect(Progression.LevelRequiredForRank("Mist", 5)).toBe(9)
		expect(Progression.LevelRequiredForRank("Ultimate", 1)).toBe(6)
		expect(Progression.LevelRequiredForRank("Ultimate", 3)).toBe(18)
	end)
end)

describe("Progression: sangrado", function()
	it("cuesta un punto y sube el tope", function()
		local c = newCharacter()
		c.level = 3
		expect(Progression.TryUpgradeBleed(c)).toBe(true)
		expect(c.bleedLevel).toBe(2)
		expect(Progression.PointsAvailable(c)).toBe(2)
		expect(BleedStacks.CapForLevel(c.bleedLevel)).toBe(6)
	end)

	it("se detiene en el nivel 15", function()
		local c = newCharacter()
		c.level = Progression.MaxLevel
		c.bleedLevel = Progression.MaxBleedLevel
		expect(Progression.CanUpgradeBleed(c)).toBe("MaxRank")
		expect(Progression.TryUpgradeBleed(c)).toBe(false)
	end)

	it("sin puntos está bloqueado", function()
		local c = newCharacter() -- nivel 1: 1 punto
		Progression.TryUpgradeBleed(c)
		expect(Progression.CanUpgradeBleed(c)).toBe("NoPoints")
	end)
end)

describe("Rangos en las habilidades", function()
	it("el rango 1 usa los valores base", function()
		local a = newAbility("HeavyShot")
		a.cooldown, a.cooldownPerRank, a.damageMultiplier, a.damagePerRank = 8, 1, 6, 1
		expect(Ability.CooldownAt(a, 1)).toBeCloseTo(8, 3)
		expect(Ability.DamageMultiplierAt(a, 1)).toBeCloseTo(6, 3)
	end)

	it("los rangos más altos escalan de forma lineal", function()
		local a = newAbility("Mist")
		a.cooldown, a.cooldownPerRank = 14, 1
		a.duration, a.durationPerRank = 2, 0.5
		a.speedMultiplier, a.speedPerRank = 1.6, 0.1
		expect(Ability.CooldownAt(a, 5)).toBeCloseTo(10, 3)
		expect(Ability.DurationAt(a, 5)).toBeCloseTo(4, 3)
		expect(Ability.SpeedMultiplierAt(a, 5)).toBeCloseTo(2, 3)
	end)

	it("el enfriamiento nunca baja del mínimo", function()
		local a = newAbility("HeavyShot")
		a.cooldown, a.cooldownPerRank = 2, 5
		expect(Ability.CooldownAt(a, 5) >= 0.1).toBe(true)
	end)

	it("el robo de vida crece con el rango y tiene tope en uno", function()
		local a = newAbility("Ultimate")
		a.lifeSteal, a.lifeStealPerRank = 0.5, 0.4
		expect(Ability.LifeStealFor(a, 100, 1)).toBe(50)
		expect(Ability.LifeStealFor(a, 100, 2)).toBe(90)
		expect(Ability.LifeStealFor(a, 100, 3)).toBe(100) -- tope: no cura más que el daño
	end)

	it("DamageFor usa el multiplicador del rango", function()
		local a = newAbility("HeavyShot")
		a.damageMultiplier, a.damagePerRank = 6, 1
		expect(Ability.DamageFor(a, 10, 1)).toBe(60)
		expect(Ability.DamageFor(a, 10, 4)).toBe(90)
	end)

	it("el rango cero es 'sin aprender'", function()
		local a = newAbility("Mist")
		expect(Ability.DescribeRank(a, 0)).toBe("Sin aprender")
		expect(Ability.DescribeRank(a, 1)).toContain("velocidad")
	end)
end)
