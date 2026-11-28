-- Perfil del jugador (bloque 6): plantilla, migraciones, completado, limpieza, revisión antes de guardar y reinicios.
-- Reemplaza a los tests de guardado de Unity (Parse_V2, SaveProgress_RoundTrip, Validate...), que eran de otro formato.
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local Save = ServerScriptService.Server.Save
local ProfileTemplate = require(Save.ProfileTemplate)
local ProfileMigrations = require(Save.ProfileMigrations)
local ProfileValidation = require(Save.ProfileValidation)
local ProfileLoader = require(Save.ProfileLoader)

local NOW = 1704067200 + 3600 -- lunes 1 de enero de 2024, 01:00 UTC
local DAY = 86400

local function loaded(data: any?, now: number?): any
	local profile = data or ProfileTemplate.New(0)
	local ok, reason = ProfileLoader.Prepare(profile, now or NOW)
	expect(reason).toBe("None")
	expect(ok).toBe(true)
	return profile
end

describe("ProfileTemplate", function()
	it("un jugador nuevo tiene los tres personajes gratis (D65)", function()
		local data = ProfileTemplate.New(NOW)
		for _, id in { "alucard", "guts", "maga" } do
			expect(data.characters[id]).never.toBe(nil)
			expect(data.characters[id].obtainedBy).toBe("start")
			expect(data.characters[id].skins).toEqual({ "default" })
		end
		expect(data.selectedCharacter).toBe("alucard")
		expect(data.version).toBe(ProfileTemplate.Version)
	end)

	it("cada perfil nuevo tiene sus propias tablas", function()
		local a, b = ProfileTemplate.New(NOW), ProfileTemplate.New(NOW)
		table.insert(a.characters.alucard.skillNodes, "core")
		a.currency.gems = 160
		expect(#b.characters.alucard.skillNodes).toBe(0)
		expect(b.currency.gems).toBe(0)
	end)

	it("la plantilla se puede guardar", function()
		local ok, problem = ProfileValidation.CheckSerializable(ProfileTemplate.New(NOW))
		expect(problem).toBe("")
		expect(ok).toBe(true)
	end)
end)

describe("ProfileMigrations", function()
	it("un perfil de una versión más nueva no se toca", function()
		local data: any = { version = ProfileTemplate.Version + 1, currency = { gems = 5 } }
		local ok, reason = ProfileMigrations.Migrate(data)
		expect(ok).toBe(false)
		expect(reason).toBe("TooNew")
		expect(data.version).toBe(ProfileTemplate.Version + 1)
		local prepared, why = ProfileLoader.Prepare(data, NOW)
		expect(prepared).toBe(false)
		expect(why).toBe("TooNew")
		expect(data.account).toBe(nil) -- no se le agregó nada
	end)

	it("aplica los pasos en orden hasta la versión actual", function()
		local steps = ProfileMigrations.Steps
		local log = {}
		steps[1] = function(data)
			table.insert(log, 1)
			data.a = true
		end
		steps[2] = function(data)
			table.insert(log, 2)
			data.b = data.a
		end
		local data: any = { version = 1 }
		local ok = ProfileMigrations.Migrate(data, 3)
		steps[1], steps[2] = nil, nil
		expect(ok).toBe(true)
		expect(log).toEqual({ 1, 2 })
		expect(data.version).toBe(3)
		expect(data.b).toBe(true)
	end)

	it("sin el paso de una versión, avisa", function()
		local ok, reason = ProfileMigrations.Migrate({ version = 1 }, 2)
		expect(ok).toBe(false)
		expect(reason).toBe("MissingStep")
	end)

	it("completa lo que falte sin borrar lo que hay", function()
		local data: any = { version = 1, currency = { gems = 320 }, characters = { alucard = { level = 7 } } }
		ProfileMigrations.Reconcile(data, NOW)
		expect(data.currency.gems).toBe(320)
		expect(data.currency.coins).toBe(0)
		expect(data.characters.alucard.level).toBe(7)
		expect(data.characters.alucard.abilityRanks).toEqual({ 0, 0, 0 })
		expect(data.characters.guts).never.toBe(nil) -- los personajes iniciales siempre están
		expect(data.daily.missions).toEqual({})
	end)

	it("también completa los personajes conseguidos después", function()
		local data: any = { version = 1, characters = { griffith = { level = 3, obtainedBy = "event" } } }
		ProfileMigrations.Reconcile(data, NOW)
		expect(data.characters.griffith.level).toBe(3)
		expect(data.characters.griffith.obtainedBy).toBe("event")
		expect(data.characters.griffith.dupes).toBe(0)
		expect(data.characters.griffith.skins).toEqual({ "default" })
	end)

	it("reemplaza valores de tipo equivocado", function()
		local data: any = { version = 1, currency = "mucho", characters = { alucard = 5 } }
		ProfileMigrations.Reconcile(data, NOW)
		expect(data.currency.gems).toBe(0)
		expect(type(data.characters.alucard)).toBe("table")
	end)
end)

describe("ProfileValidation.Sanitize", function()
	it("corrige el progreso imposible de un personaje", function()
		local data = ProfileTemplate.New(NOW)
		local c = data.characters.alucard
		c.level, c.xp, c.bleedLevel, c.abilityRanks = 99, -5, 0, { 9, -2 } -- tamaño y valores inválidos
		c.dupes = 7
		ProfileValidation.Sanitize(data)
		expect(c.level).toBe(30)
		expect(c.xp).toBe(0)
		expect(c.bleedLevel).toBe(1)
		expect(c.abilityRanks).toEqual({ 5, 0, 0 })
		expect(c.dupes).toBe(ProfileTemplate.MaxDupes)
	end)

	it("la definitiva no pasa de rango tres", function()
		local data = ProfileTemplate.New(NOW)
		data.characters.guts.abilityRanks = { 5, 5, 5 }
		ProfileValidation.Sanitize(data)
		expect(data.characters.guts.abilityRanks).toEqual({ 5, 5, 3 })
	end)

	it("arregla NaN, infinitos, negativos y decimales en las monedas", function()
		local data = ProfileTemplate.New(NOW)
		data.currency.gems, data.currency.coins, data.currency.dupePoints = 0 / 0, math.huge, -40
		data.currency.prestigeCoins = 12.7
		ProfileValidation.Sanitize(data)
		expect(data.currency).toEqual({ gems = 0, coins = 0, dupePoints = 0, prestigeCoins = 12 })
	end)

	it("la skin elegida tiene que ser una que tenga", function()
		local data = ProfileTemplate.New(NOW)
		local c = data.characters.maga
		c.skins = { "otoño", "otoño", 5 }
		c.selectedSkin = "verano"
		ProfileValidation.Sanitize(data)
		expect(c.skins).toEqual({ "default", "otoño" })
		expect(c.selectedSkin).toBe("default")
	end)

	it("el personaje elegido tiene que ser uno que tenga", function()
		local data = ProfileTemplate.New(NOW)
		data.selectedCharacter = "griffith"
		ProfileValidation.Sanitize(data)
		expect(data.selectedCharacter).toBe("alucard")
	end)

	it("las listas que crecen solas tienen tope y se quedan con lo último", function()
		local data = ProfileTemplate.New(NOW)
		for i = 1, ProfileTemplate.MaxGachaHistory + 5 do
			table.insert(data.gacha.history, { at = i, banner = "character", result = "coins" })
		end
		for i = 1, ProfileTemplate.MaxPurchases + 3 do
			table.insert(data.purchases, `compra{i}`)
		end
		ProfileValidation.Sanitize(data)
		expect(#data.gacha.history).toBe(ProfileTemplate.MaxGachaHistory)
		expect(data.gacha.history[1].at).toBe(6)
		expect(#data.purchases).toBe(ProfileTemplate.MaxPurchases)
		expect(data.purchases[1]).toBe("compra4")
	end)

	it("los boosts sin sentido se descartan", function()
		local data = ProfileTemplate.New(NOW)
		data.boosts = {
			{ kind = "xp", multiplier = 1.5, remainingSeconds = 600 },
			{ kind = "gems", multiplier = 2, remainingSeconds = 600 },
			{ kind = "coins", multiplier = 2, remainingSeconds = 0 },
			{ kind = "coins", multiplier = 0 / 0, remainingSeconds = 60 },
		}
		ProfileValidation.Sanitize(data)
		expect(data.boosts).toEqual({ { kind = "xp", multiplier = 1.5, remainingSeconds = 600 } })
	end)

	it("el siguiente uid de artefacto nunca repite uno existente", function()
		local data = ProfileTemplate.New(NOW)
		data.inventory.artifacts = { { uid = 4, id = "anillo" }, { uid = 9, id = "capa" } }
		data.inventory.nextArtifactUid = 2
		ProfileValidation.Sanitize(data)
		expect(data.inventory.nextArtifactUid).toBe(10)
	end)

	it("los materiales en cero o negativos desaparecen", function()
		local data = ProfileTemplate.New(NOW)
		data.inventory.materials = { hueso = 3, polvo = 0, gema = -2 }
		ProfileValidation.Sanitize(data)
		expect(data.inventory.materials).toEqual({ hueso = 3 })
	end)
end)

describe("ProfileValidation.CheckSerializable", function()
	it("detecta lo que haría fallar el guardado", function()
		-- selene: allow(mixed_table) -- las tablas mezcladas son a propósito: el guardado tiene que rechazarlas
		local cases = {
			{ { a = 0 / 0 }, "perfil.a: número no finito" },
			{ { a = function() end }, "perfil.a: tipo function no se puede guardar" },
			{ { list = { 1, 2, [4] = 4 } }, "perfil.list: lista con huecos" },
			{ { mixed = { 1, x = 2 } }, "perfil.mixed: mezcla claves de texto y números" },
			{ { [true :: any] = 1 }, "perfil: clave de tipo boolean" },
		}
		for _, case in cases do
			local ok, problem = ProfileValidation.CheckSerializable(case[1])
			expect(ok).toBe(false)
			expect(problem).toBe(case[2])
		end
		local cyclic = {}
		cyclic.self = cyclic
		expect((ProfileValidation.CheckSerializable(cyclic))).toBe(false)
	end)
end)

describe("ProfileLoader", function()
	it("un perfil nuevo queda con la fecha de creación y de entrada", function()
		local data = loaded()
		expect(data.account.createdAt).toBe(NOW)
		expect(data.account.lastLoginAt).toBe(NOW)
	end)

	it("al volver otro día se reinicia lo diario, y lo semanal solo al cambiar de semana", function()
		local data = loaded()
		data.daily.dailyModeDone = true
		data.daily.playSeconds = 1200
		data.daily.playRewardsClaimed = { 5, 10 }
		data.weekly.weeklyModeClaimed = true
		data.gacha.characterPity = 85

		loaded(data, NOW + 2 * DAY) -- miércoles
		expect(data.daily.dailyModeDone).toBe(false)
		expect(data.daily.playSeconds).toBe(0)
		expect(data.daily.playRewardsClaimed).toEqual({})
		expect(data.weekly.weeklyModeClaimed).toBe(true)

		loaded(data, NOW + 7 * DAY) -- lunes siguiente
		expect(data.weekly.weeklyModeClaimed).toBe(false)
		expect(data.gacha.characterPity).toBe(85) -- D65: el pity nunca se borra
	end)

	it("el mismo día no reinicia nada", function()
		local data = loaded()
		data.daily.dailyModeDone = true
		local daily, weekly = ProfileLoader.RefreshResets(data, NOW + 3600)
		expect(daily).toBe(false)
		expect(weekly).toBe(false)
		expect(data.daily.dailyModeDone).toBe(true)
	end)

	it("lo que deja la carga se puede guardar", function()
		local ok, problem = ProfileValidation.CheckSerializable(loaded())
		expect(problem).toBe("")
		expect(ok).toBe(true)
	end)
end)
