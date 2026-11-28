--!strict
-- Lo que se hace con un perfil recién abierto, y los reinicios diarios y semanales. Son funciones puras (no usan
-- ProfileStore) para poder probarlas; PlayerData las llama.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ResetClock = require(ReplicatedStorage.Shared.Rules.ResetClock)
local ProfileMigrations = require(script.Parent.ProfileMigrations)
local ProfileValidation = require(script.Parent.ProfileValidation)

local ProfileLoader = {}

-- Reinicia lo diario y lo semanal si cambió el día o la semana (00:00 UTC, D63). Devuelve qué se reinició.
function ProfileLoader.RefreshResets(data: any, now: number): (boolean, boolean)
	local day, week = ResetClock.Day(now), ResetClock.Week(now)
	local daily, weekly = data.daily, data.weekly
	local dailyReset = daily.day ~= day
	if dailyReset then
		daily.day = day
		daily.missions = {}
		daily.dailyModeDone = false
		daily.playSeconds = 0
		daily.playRewardsClaimed = {}
	end
	local weeklyReset = weekly.week ~= week
	if weeklyReset then
		weekly.week = week
		weekly.missions = {}
		weekly.weeklyModeClaimed = false
	end
	return dailyReset, weeklyReset
end

-- Prepara un perfil recién abierto: migra, completa, corrige y aplica los reinicios. Devuelve ok y el motivo
-- ("None", "TooNew", "MissingStep"). Si no está ok, el perfil quedó sin tocar.
function ProfileLoader.Prepare(data: any, now: number): (boolean, string)
	local ok, reason = ProfileMigrations.Migrate(data)
	if not ok then
		return false, reason
	end
	ProfileMigrations.Reconcile(data, now)
	ProfileValidation.Sanitize(data)
	ProfileLoader.RefreshResets(data, now)
	if data.account.createdAt <= 0 then
		data.account.createdAt = now
	end
	data.account.lastLoginAt = now
	return true, "None"
end

return ProfileLoader
