-- Nuevo en Roblox (D61, fase 4): desbloqueo de zonas al vencer al jefe principal y récords del tiempo extra (Normal) y
-- de la ronda alcanzada (Endless), guardados en el perfil.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local RunRecords = require(ReplicatedStorage.Shared.Rules.RunRecords)
local ProfileTemplate = require(ServerScriptService.Server.Save.ProfileTemplate)

describe("RunRecords", function()
	it("vencer al jefe principal desbloquea la zona una sola vez", function()
		local save = ProfileTemplate.New(0)
		expect(RunRecords.MainBossDefeated(save, "zona_vampiro")).toBe(true)
		expect(save.zones.defeatedMainBoss.zona_vampiro).toBe(true)
		expect(save.firstClears.zona_vampiro).toBe(true)
		expect(RunRecords.MainBossDefeated(save, "zona_vampiro")).toBe(false)
	end)

	it("el récord del tiempo extra guarda los segundos enteros", function()
		local save = ProfileTemplate.New(0)
		expect(RunRecords.Finish(save, "Normal", "zona_vampiro", 75.6, 15)).toBe(true)
		expect(save.records.overtimeSeconds.zona_vampiro).toBe(75)
	end)

	it("un récord peor no pisa al mejor", function()
		local save = ProfileTemplate.New(0)
		RunRecords.Finish(save, "Normal", "zona_vampiro", 75, 15)
		expect(RunRecords.Finish(save, "Normal", "zona_vampiro", 60, 15)).toBe(false)
		expect(save.records.overtimeSeconds.zona_vampiro).toBe(75)
	end)

	it("Endless guarda la ronda alcanzada", function()
		local save = ProfileTemplate.New(0)
		RunRecords.Finish(save, "Endless", "zona_maga", 0, 18)
		expect(RunRecords.Finish(save, "Endless", "zona_maga", 0, 22)).toBe(true)
		expect(save.records.endlessRound.zona_maga).toBe(22)
		expect(save.records.overtimeSeconds.zona_maga).toBeNil()
	end)

	it("los otros modos no guardan récord", function()
		local save = ProfileTemplate.New(0)
		expect(RunRecords.Finish(save, "Weekly", "zona_vampiro", 100, 15)).toBe(false)
	end)

	it("sin perfil cargado no hace nada", function()
		expect(RunRecords.MainBossDefeated(nil, "zona_vampiro")).toBe(false)
		expect(RunRecords.Finish(nil, "Normal", "zona_vampiro", 10, 15)).toBe(false)
	end)

	it("crea las tablas si un perfil raro no las trae", function()
		local save = {}
		expect(RunRecords.MainBossDefeated(save, "zona_vampiro")).toBe(true)
		expect(RunRecords.Finish(save, "Normal", "zona_vampiro", 5, 15)).toBe(true)
	end)
end)
