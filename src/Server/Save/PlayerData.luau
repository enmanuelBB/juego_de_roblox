--!strict
-- Abre y cierra el perfil de cada jugador con ProfileStore (docs/GUARDADO.md).
-- - Una clave por jugador: "player_<UserId>" (para poder borrar sus datos si Roblox lo pide).
-- - En Studio usa el almacén "PlayerData_Studio"; si la API de datos está apagada, ProfileStore trabaja en memoria
--   y no escribe nada real.
-- - Solo el servidor cambia el perfil. Los demás sistemas lo leen con PlayerData.Get(player).
-- - Mientras el jugador está en el juego corre su tiempo jugado y sus boosts (D63, D65), y se aplican los reinicios
--   diarios y semanales aunque no salga.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local ProfileStore = require(ServerStorage.ServerPackages.ProfileStore)
local Signal = require(ReplicatedStorage.Packages.Signal)
local BoostRules = require(ReplicatedStorage.Shared.Rules.BoostRules)
local ProfileTemplate = require(script.Parent.ProfileTemplate)
local ProfileLoader = require(script.Parent.ProfileLoader)
local ProfileValidation = require(script.Parent.ProfileValidation)

local PlayerData = {}

PlayerData.StoreName = if RunService:IsStudio() then "PlayerData_Studio" else "PlayerData"
PlayerData.TickSeconds = 1

-- Se dispara cuando el perfil de un jugador quedó listo: (player, data).
PlayerData.Loaded = Signal.new()

local store = ProfileStore.New(PlayerData.StoreName, ProfileTemplate.New(0))
local profiles: { [Player]: any } = {}

local KICK_LOAD = "No pudimos cargar tus datos. Vuelve a entrar en un momento."
local KICK_TOO_NEW = "El juego se está actualizando. Vuelve a entrar para jugar la versión nueva."
local KICK_ELSEWHERE = "Tus datos se abrieron en otro servidor. Vuelve a entrar."

function PlayerData.KeyFor(userId: number): string
	return `player_{userId}`
end

-- El perfil del jugador, o nil si todavía no cargó (o ya salió).
function PlayerData.Get(player: Player): any
	local profile = profiles[player]
	return if profile then profile.Data else nil
end

local function onPlayerAdded(player: Player)
	local profile = store:StartSessionAsync(PlayerData.KeyFor(player.UserId), {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})
	if profile == nil then
		player:Kick(KICK_LOAD)
		return
	end
	profile:AddUserId(player.UserId)

	local ok, reason = ProfileLoader.Prepare(profile.Data, os.time())
	if not ok then
		warn(`[PlayerData] perfil de {player.UserId} sin abrir: {reason}`)
		profile:EndSession() -- el perfil quedó sin tocar
		player:Kick(if reason == "TooNew" then KICK_TOO_NEW else KICK_LOAD)
		return
	end

	-- Antes de cada guardado: corregir y revisar que se pueda guardar (un valor malo haría fallar todo).
	profile.OnSave:Connect(function()
		ProfileValidation.Sanitize(profile.Data)
		local serializable, problem = ProfileValidation.CheckSerializable(profile.Data)
		if not serializable then
			warn(`[PlayerData] el perfil de {player.UserId} no se puede guardar: {problem}`)
		end
	end)
	profile.OnSessionEnd:Connect(function()
		profiles[player] = nil
		player:Kick(KICK_ELSEWHERE)
	end)

	if player.Parent ~= Players then
		profile:EndSession() -- salió mientras cargaba
		return
	end
	profiles[player] = profile
	player:SetAttribute("DatosCargados", true) -- el cliente espera esto antes de mostrar la interfaz
	PlayerData.Loaded:Fire(player, profile.Data)
end

local function onPlayerRemoving(player: Player)
	local profile = profiles[player]
	if profile then
		profiles[player] = nil
		profile:EndSession()
	end
end

-- Tiempo jugado, boosts y reinicios, solo para los jugadores que están dentro.
local function tick(dt: number)
	local now = os.time()
	for _, profile in profiles do
		local data = profile.Data
		ProfileLoader.RefreshResets(data, now)
		data.account.playSeconds += dt
		data.daily.playSeconds += dt
		BoostRules.Tick(data.boosts, dt)
	end
end

local started = false

function PlayerData.Start()
	if started then
		return
	end
	started = true
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(PlayerData.TickSeconds)
			local now = os.clock()
			tick(now - last)
			last = now
		end
	end)
end

return PlayerData
