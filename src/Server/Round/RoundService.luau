--!strict
-- La partida: rondas de RoundPlanner/WaveBuilder, vida del portón y Game Over (fase 3), y los modos Normal y Endless
-- con las 3 zonas (fase 4, D61):
-- - Normal: 15 rondas; al limpiar la última (jefe principal) empieza el tiempo extra: enemigos sin parar con la mezcla
--   de la ronda 15 y +25% de vida cada 15 s, hasta que cae el portón. Ya no hay victoria: lo que queda es el récord.
-- - Endless: rondas sin fin (jefes cada 15).
-- - Vencer al jefe principal de la zona la marca como vencida en el perfil de cada jugador (desbloquea la siguiente);
--   al caer el portón se guarda el récord (RunRecords).
-- Empieza sola unos segundos después de que haya un jugador con el perfil cargado. Cada ronda toma la cantidad de
-- jugadores al empezar (más jugadores, más vida y más enemigos).
-- Estado para los clientes en atributos de workspace: Modo, Zona, Ronda, TiempoExtra, PortonVida, PortonVidaMax,
-- EnemigosVivos, GameOver.
-- Solo en Studio: ModoDePrueba, ZonaDePrueba, RondaInicialDePrueba, VidaPortonDePrueba y EnemigosExtraDePrueba.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameModes = require(Shared.Data.GameModes)
local Zones = require(Shared.Data.Zones)
local RoundPlanner = require(Shared.Rules.RoundPlanner)
local WaveBuilder = require(Shared.Rules.WaveBuilder)
local RateLimiter = require(Shared.Rules.RateLimiter)
local RunRecords = require(Shared.Rules.RunRecords)
local VoteTally = require(Shared.Rules.VoteTally)
local Remotes = require(Shared.Net.Remotes)
local Signal = require(ReplicatedStorage.Packages.Signal)
local Enemies = script.Parent.Parent.Enemies
local EnemyService = require(Enemies.EnemyService)
local ProjectileService = require(Enemies.ProjectileService)
local BossBrain = require(Enemies.BossBrain)
local PlayerData = require(script.Parent.Parent.Save.PlayerData)

local RoundService = {}

-- PROVISIONAL: no se pudo leer el maxHealth de BaseHealth en la escena de Unity (Unity cerrado, escena en binario).
RoundService.GateMaxHealth = 100
RoundService.Mode = "Normal"
RoundService.Zone = "zona_vampiro"
-- Fase 6 (proyecto 2, decisiones del usuario): la partida empieza cuando votan todos ("Empezar partida") y, tras una
-- cuenta atrás corta, la ronda 1; entre rondas hay una pausa de 20 s que se salta si todos los de pie pulsan "Listo".
RoundService.FirstRoundDelay = 3 -- cuenta atrás tras la votación de inicio
RoundService.BetweenRounds = 20 -- segundos de pausa entre rondas
RoundService.SupportedModes = { Normal = true, Endless = true } -- fase 4; los demás modos, más adelante

RoundService.GameStarted = Signal.new()
RoundService.GameOver = Signal.new()
RoundService.Restarted = Signal.new()
-- RoundCleared(ronda): se superó esa ronda (la XP extra de la partida).
RoundService.RoundCleared = Signal.new()

local PHASES = {
	Waiting = "Espera",
	Countdown = "CuentaAtras",
	Playing = "Ronda",
	Break = "Pausa",
	Overtime = "TiempoExtra",
	Over = "Fin",
}
local votes = VoteTally.new()

type State = "Waiting" | "Countdown" | "Playing" | "Break" | "Overtime" | "Over"

local state: State = "Waiting"
local mode = RoundService.Mode
local zone = RoundService.Zone
local firstRound = 1
local round = 0
local gateHealth = RoundService.GateMaxHealth
local timer = 0
local queue: { string } = {}
local spawnInterval = 1
local spawnTimer = 0
local healthScale = 1
local finalRound = false
local mainBossRound = false
-- tiempo extra
local overtimeMix: { string } = {}
local overtimeNext = 1
local overtimeSeconds = 0
local overtimeBaseScale = 1
-- Para el resumen del Game Over (fase 6): cuándo empezó la ronda 1 y cuántos enemigos murieron en la partida.
local startedAt: number? = nil
local kills = 0
local summaryExtras: (Player) -> { [string]: any } = function(_player: Player)
	return {}
end

local function studioAttribute(name: string): any
	return if RunService:IsStudio() then workspace:GetAttribute(name) else nil
end

-- Vida máxima del portón. Solo en Studio, VidaPortonDePrueba (número) la reemplaza para probar sin que caiga.
local function gateMax(): number
	local test = studioAttribute("VidaPortonDePrueba")
	if type(test) == "number" and test > 0 then
		return math.floor(test)
	end
	return RoundService.GateMaxHealth
end

local function context(): RoundPlanner.Context
	return {
		Mode = mode,
		Zone = zone,
		Players = math.clamp(#Players:GetPlayers(), 1, 4),
		Modifiers = {},
	}
end

-- Modo, zona y ronda inicial de esta partida (los de prueba en Studio). Sin lobby, una zona que algún jugador no tiene
-- desbloqueada no se puede jugar: se juega la primera.
local function configure()
	mode = RoundService.Mode
	local testMode = studioAttribute("ModoDePrueba")
	if type(testMode) == "string" then
		mode = testMode
	end
	if not RoundService.SupportedModes[mode] then
		warn(`[Ronda] El modo {mode} todavía no existe en Roblox: se juega Normal`)
		mode = "Normal"
	end

	zone = RoundService.Zone
	local testZone = studioAttribute("ZonaDePrueba")
	if type(testZone) == "string" then
		zone = testZone
	end
	if Zones.Get(zone) == nil then
		warn(`[Ronda] No existe la zona {zone}: se juega {Zones.Order[1]}`)
		zone = Zones.Order[1]
	end
	for _, player in Players:GetPlayers() do
		local data = PlayerData.Get(player)
		local defeated = data and data.zones and data.zones.defeatedMainBoss or {}
		if not Zones.IsUnlocked(zone, defeated) then
			warn(`[Ronda] {player.Name} no tiene desbloqueada {zone}: se juega {Zones.Order[1]}`)
			zone = Zones.Order[1]
			break
		end
	end

	local testRound = studioAttribute("RondaInicialDePrueba")
	firstRound = if type(testRound) == "number" and testRound >= 1 then math.floor(testRound) else 1
	round = firstRound - 1
end

local function publish()
	workspace:SetAttribute("Modo", mode)
	workspace:SetAttribute("Zona", zone)
	workspace:SetAttribute("Ronda", round)
	-- Durante el tiempo extra y, al terminar, el resultado (para el HUD del Game Over).
	local showOvertime = state == "Overtime" or (state == "Over" and overtimeSeconds > 0)
	workspace:SetAttribute("TiempoExtra", if showOvertime then math.floor(overtimeSeconds) else nil)
	workspace:SetAttribute("PortonVida", gateHealth)
	workspace:SetAttribute("PortonVidaMax", gateMax())
	workspace:SetAttribute("EnemigosVivos", EnemyService.Alive() + #queue)
	workspace:SetAttribute("GameOver", state == "Over")
	workspace:SetAttribute("Fase", PHASES[state])
	local timed = state == "Countdown" or state == "Break"
	workspace:SetAttribute("PausaTermina", if timed then workspace:GetServerTimeNow() + timer else nil)
	local voting = state == "Waiting" or state == "Break"
	local eligible = if state == "Waiting" then RoundService.StartVoters() else RoundService.ReadyVoters()
	workspace:SetAttribute("Votos", if voting then votes:Count(eligible) else nil)
	workspace:SetAttribute("VotosNecesarios", if voting then #eligible else nil)
	for _, player in Players:GetPlayers() do
		player:SetAttribute("Voto", voting and votes:Has(player))
	end
end

-- Quién vota "Empezar partida": todos los jugadores con el perfil cargado.
function RoundService.StartVoters(): { Player }
	local out = {}
	for _, player in Players:GetPlayers() do
		if PlayerData.Get(player) ~= nil then
			table.insert(out, player)
		end
	end
	return out
end

-- Quién vota "Listo" en la pausa: los de pie (un caído no traba la votación).
function RoundService.ReadyVoters(): { Player }
	local out = {}
	for _, player in RoundService.StartVoters() do
		if player:GetAttribute("Caido") ~= true then
			table.insert(out, player)
		end
	end
	return out
end

function RoundService.IsBreak(): boolean
	return state == "Break"
end

-- La fase en texto ("Espera", "CuentaAtras", "Ronda", "Pausa", "TiempoExtra", "Fin"), como el atributo Fase.
function RoundService.Phase(): string
	return PHASES[state]
end

-- True desde que empieza la primera ronda (en Unity, las habilidades solo se usan desde la primera oleada).
function RoundService.IsStarted(): boolean
	return state == "Playing" or state == "Break" or state == "Overtime"
end

-- Lo que el resumen de cada jugador agrega desde fuera (oro ganado y mejoras compradas), para no requerir la
-- economía desde aquí.
function RoundService.SetSummaryExtras(fn: (Player) -> { [string]: any })
	summaryExtras = fn
end

function RoundService.IsOver(): boolean
	return state == "Over"
end

local function startRound()
	round += 1
	local plan = RoundPlanner.Build(context(), round)
	queue = WaveBuilder.Interleave(plan.Groups)
	if plan.Boss then
		table.insert(queue, plan.Boss)
	end
	spawnInterval = math.max(0.05, plan.SpawnInterval)
	-- Solo en Studio, para medir el rendimiento: EnemigosExtraDePrueba suma enemigos normales a cada ronda (una ronda
	-- real trae como mucho GameModes.MaxEnemiesPerRound) y los hace aparecer de a 20 por segundo.
	local extra = studioAttribute("EnemigosExtraDePrueba")
	if type(extra) == "number" and extra > 0 then
		for _ = 1, math.floor(extra) do
			table.insert(queue, "enemy_normal")
		end
		spawnInterval = math.min(spawnInterval, 0.05)
	end
	spawnTimer = 0
	healthScale = plan.HealthScale
	finalRound = plan.IsFinalRound
	mainBossRound = plan.IsMainBoss
	state = "Playing"
	votes:Clear()
	if round == firstRound then
		startedAt = os.clock()
		kills = 0
		RoundService.GameStarted:Fire()
	end
	print(
		`[Ronda] {mode} {zone} ronda {round}: {#queue} enemigos, vida x{string.format("%.2f", healthScale)}`
	)
end

local function startOvertime()
	local ctx = context()
	local plan = RoundPlanner.Build(ctx, round)
	overtimeMix = WaveBuilder.Interleave(plan.Groups)
	overtimeNext = 1
	overtimeSeconds = 0
	overtimeBaseScale = RoundPlanner.HealthScale(ctx, round)
	spawnInterval = math.max(0.05, plan.SpawnInterval)
	spawnTimer = 0
	state = "Overtime"
	print("[Ronda] ¡Tiempo extra!")
end

local function eachProfile(fn: (any) -> ())
	for _, player in Players:GetPlayers() do
		local data = PlayerData.Get(player)
		if data then
			fn(data)
		end
	end
end

local function finish()
	state = "Over"
	EnemyService.SetPaused(true)
	BossBrain.SetPaused(true)
	ProjectileService.Clear() -- como EnemyProjectile.cs, que se destruye con GameState.IsGameOver
	table.clear(queue)
	eachProfile(function(data)
		if RunRecords.Finish(data, mode, zone, overtimeSeconds, round) then
			print(`[Ronda] Récord nuevo en {zone} ({mode})`)
		end
	end)
	-- Resumen de cada jugador (atributo Resumen, JSON); lo muestra la pantalla del Game Over.
	local seconds = if startedAt then math.floor(os.clock() - startedAt) else 0
	for _, player in Players:GetPlayers() do
		local summary = summaryExtras(player)
		summary.mode = mode
		summary.zone = zone
		summary.round = round
		summary.overtime = math.floor(overtimeSeconds)
		summary.seconds = seconds
		summary.kills = kills
		summary.cause = "gate"
		player:SetAttribute("Resumen", HttpService:JSONEncode(summary))
	end
	RoundService.GameOver:Fire()
	print(`[Ronda] Game Over: cayó el portón (ronda {round}, tiempo extra {math.floor(overtimeSeconds)} s)`)
end

local function restart()
	EnemyService.Clear()
	ProjectileService.Clear()
	BossBrain.Clear()
	EnemyService.SetPaused(false)
	table.clear(queue)
	configure()
	overtimeSeconds = 0
	gateHealth = gateMax()
	state = "Waiting"
	votes:Clear()
	startedAt = nil
	kills = 0
	for _, player in Players:GetPlayers() do
		player:SetAttribute("Resumen", nil)
	end
	RoundService.Restarted:Fire()
	print("[Ronda] Partida reiniciada")
end

local function roundCleared()
	RoundService.RoundCleared:Fire(round)
	if mainBossRound then
		eachProfile(function(data)
			RunRecords.MainBossDefeated(data, zone)
		end)
		print(`[Ronda] Jefe principal de {zone} vencido`)
	end
	if finalRound and RoundPlanner.HasOvertime(context()) then
		startOvertime()
	elseif finalRound then
		finish() -- un modo con final y sin tiempo extra (todavía ninguno en esta fase)
	else
		state = "Break"
		timer = RoundService.BetweenRounds
		votes:Clear()
	end
end

local function step(dt: number)
	if state == "Waiting" then
		-- Ya no empieza sola: espera a que voten todos (botón "Empezar partida").
		if votes:Complete(RoundService.StartVoters()) then
			configure()
			gateHealth = gateMax()
			state = "Countdown"
			timer = RoundService.FirstRoundDelay
			votes:Clear()
		end
	elseif state == "Break" and votes:Complete(RoundService.ReadyVoters()) then
		startRound() -- todos los de pie pulsaron "Listo": se salta lo que quedaba de pausa
	elseif state == "Countdown" or state == "Break" then
		timer -= dt
		if timer <= 0 then
			startRound()
		end
	elseif state == "Playing" then
		spawnTimer -= dt
		while #queue > 0 and spawnTimer <= 0 do
			EnemyService.Spawn(table.remove(queue, 1) :: string, healthScale)
			spawnTimer += spawnInterval
		end
		if #queue == 0 and EnemyService.Alive() == 0 then
			roundCleared()
		end
	elseif state == "Overtime" then
		overtimeSeconds += dt
		spawnTimer -= dt
		while spawnTimer <= 0 and #overtimeMix > 0 do
			spawnTimer += spawnInterval
			if EnemyService.Alive() < GameModes.MaxEnemiesPerRound then
				local scale = overtimeBaseScale * RoundPlanner.OvertimeMultiplier(overtimeSeconds)
				EnemyService.Spawn(overtimeMix[overtimeNext], scale)
				overtimeNext = overtimeNext % #overtimeMix + 1
			end
		end
	end
	publish()
end

function RoundService.Start()
	local blockout = workspace:WaitForChild("Blockout") :: Model
	local ground = blockout:WaitForChild("BLOCKOUT_Suelo") :: BasePart
	local blocked: { BasePart } = {}
	for _, child in blockout:GetChildren() do
		if child:IsA("BasePart") and child.CanCollide and child ~= ground then
			table.insert(blocked, child)
		end
	end
	EnemyService.Start({
		Ground = ground,
		Gate = blockout:WaitForChild("BLOCKOUT_Porton") :: BasePart,
		SpawnZone = blockout:WaitForChild("BLOCKOUT_ZonaAparicion") :: BasePart,
		Blocked = blocked,
	})
	ProjectileService.Start()
	BossBrain.Start()

	EnemyService.Died:Connect(function()
		if RoundService.IsStarted() then
			kills += 1
		end
	end)
	EnemyService.GateHit:Connect(function(damage: number)
		if not RoundService.IsStarted() then
			return
		end
		gateHealth = math.max(0, gateHealth - damage)
		if gateHealth <= 0 then
			finish()
		end
	end)

	local limiters: { [Player]: RateLimiter.RateLimiter } = {}
	Players.PlayerRemoving:Connect(function(player)
		limiters[player] = nil
	end)
	local voteLimiters: { [Player]: RateLimiter.RateLimiter } = {}
	local function onVote(player: Player, phase: string)
		local limiter = voteLimiters[player] or RateLimiter.new(3, 3)
		voteLimiters[player] = limiter
		if limiter:Allow(os.clock()) and state == phase then
			votes:Toggle(player)
			publish()
		end
	end
	Remotes.Get("VoteStart").OnServerEvent:Connect(function(player: Player)
		onVote(player, "Waiting")
	end)
	Remotes.Get("VoteReady").OnServerEvent:Connect(function(player: Player)
		if player:GetAttribute("Caido") ~= true then
			onVote(player, "Break")
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		votes:Remove(player)
		voteLimiters[player] = nil
	end)
	Remotes.Get("Restart").OnServerEvent:Connect(function(player: Player)
		local limiter = limiters[player] or RateLimiter.new(2, 2)
		limiters[player] = limiter
		if limiter:Allow(os.clock()) and state == "Over" then
			restart()
		end
	end)

	workspace:SetAttribute("Victoria", nil)
	gateHealth = gateMax()
	publish()
	RunService.Heartbeat:Connect(step)
end

return RoundService
