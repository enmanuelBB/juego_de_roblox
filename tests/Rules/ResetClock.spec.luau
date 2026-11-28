-- Reinicio diario y semanal (D63): 00:00 UTC, la semana empieza el lunes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local ResetClock = require(ReplicatedStorage.Shared.Rules.ResetClock)

local MONDAY = 1704067200 -- lunes 1 de enero de 2024, 00:00 UTC
local DAY = 86400

describe("ResetClock", function()
	it("el día cambia justo a las 00:00 UTC", function()
		expect(ResetClock.Day(MONDAY - 1)).toBe(ResetClock.Day(MONDAY) - 1)
		expect(ResetClock.Day(MONDAY + DAY - 1)).toBe(ResetClock.Day(MONDAY))
		expect(ResetClock.Day(MONDAY + DAY)).toBe(ResetClock.Day(MONDAY) + 1)
	end)

	it("la semana cambia el lunes, no otro día", function()
		local week = ResetClock.Week(MONDAY)
		expect(ResetClock.Week(MONDAY - 1)).toBe(week - 1) -- domingo 23:59:59
		expect(ResetClock.Week(MONDAY + 6 * DAY + DAY - 1)).toBe(week) -- domingo siguiente 23:59:59
		expect(ResetClock.Week(MONDAY + 7 * DAY)).toBe(week + 1)
	end)

	it("cuenta lo que falta para el próximo reinicio", function()
		expect(ResetClock.SecondsUntilNextDay(MONDAY)).toBe(DAY)
		expect(ResetClock.SecondsUntilNextDay(MONDAY + DAY - 10)).toBe(10)
		expect(ResetClock.SecondsUntilNextWeek(MONDAY)).toBe(7 * DAY)
		expect(ResetClock.SecondsUntilNextWeek(MONDAY + 3 * DAY + 60)).toBe(4 * DAY - 60)
	end)
end)
