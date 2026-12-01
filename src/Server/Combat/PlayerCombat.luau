--!strict
-- Combate de cada jugador en el servidor: lo común a todos los personajes (fase 5, diseño
-- docs/superpowers/specs/2026-12-01-fase5-guts-frieren-design.md, enfoque 1 del usuario). Conecta los remotes, valida
-- los tipos y el tope de peticiones, mira que la partida haya empezado y que el jugador no esté caído, y pasa la
-- petición al kit de su personaje (Kits/<Nombre>), que es el dueño de sus reglas.
-- El personaje sale del `selectedCharacter` del perfil, si el jugador lo tiene (D68). SelectCharacter lo cambia antes
-- de la partida o en el Game Over (tecla C provisional, hasta la pantalla de selección de la fase 6).
-- Atributos comunes del jugador: Personaje, Rango1..3, ListoEn1..3 (hora de workspace:GetServerTimeNow()) e
-- ImpactosRechazados; cada kit publica los suyos.
-- Solo en Studio: workspace.RangosDePrueba ("q,e,f", p. ej. "3,3,1") y workspace.NivelSangradoDePrueba reemplazan a
-- los del perfil en la partida, sin guardarlos; workspace.MultiplicadorDanoDePrueba multiplica el daño del arma.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared.Data.GameData)
local RateLimiter = require(Shared.Rules.RateLimiter)
local UpgradeType = require(Shared.Data.UpgradeType)
local Remotes = require(Shared.Net.Remotes)

local Server = script.Parent.Parent
local EnemyService = require(Server.Enemies.EnemyService)
local RoundService = require(Server.Round.RoundService)
local PlayerData = require(Server.Save.PlayerData)
local PlayerLife = require(script.Parent.PlayerLife)
local Common = require(script.Parent.Kits.Common)
local Souls = require(script.Parent.Souls)
local RunProgress = require(Server.Run.RunProgress)

local PlayerCombat = {}

-- Personajes con kit, en el orden en que los recorre la tecla C.
PlayerCombat.Order = { "alucard", "guts", "maga" }
local KITS: { [string]: any } = {
	alucard = require(script.Parent.Kits.Alucard),
	guts = require(script.Parent.Kits.Guts),
	maga = require(script.Parent.Kits.Frieren),
}

type State = {
	Kit: any,
	CharacterId: string,
	Published: { [string]: any },
	Limits: {
		Fire: RateLimiter.RateLimiter,
		Cast: RateLimiter.RateLimiter,
		Reload: RateLimiter.RateLimiter,
		Charge: RateLimiter.RateLimiter,
		Select: RateLimiter.RateLimiter,
		Spend: RateLimiter.RateLimiter,
	},
}

local states: { [Player]: State } = {}

-- Rangos de Q/E/F y nivel de sangrado: los de la partida (RunProgress; fase 6, proyecto 2: las habilidades se
-- desbloquean y suben dentro de la partida). Copias: el kit guarda las suyas.
local function ranksOf(player: Player): ({ number }, number)
	local run = RunProgress.Get(player)
	return table.clone(run.abilityRanks), run.bleedLevel
end

-- Un personaje que el jugador puede usar: existe, tiene kit y está en su perfil.
local function isPlayable(data: any, id: any): boolean
	return type(id) == "string"
		and KITS[id] ~= nil
		and GameData.Character(id) ~= nil
		and data ~= nil
		and data.characters ~= nil
		and data.characters[id] ~= nil
end

local function selectedOf(player: Player): string
	local data = PlayerData.Get(player)
	local id = data and data.selectedCharacter
	return if isPlayable(data, id) then id else PlayerCombat.Order[1]
end

local function buildKit(player: Player, characterId: string): any
	local ranks, bleedLevel = ranksOf(player)
	PlayerLife.SetCharacter(player, characterId)
	return KITS[characterId].new(player, ranks, bleedLevel)
end

local function stateOf(player: Player): State?
	local state = states[player]
	if state == nil and PlayerData.Get(player) ~= nil then
		local id = selectedOf(player)
		state = {
			Kit = buildKit(player, id),
			CharacterId = id,
			Published = {},
			Limits = {
				Fire = RateLimiter.new(15, 5),
				Cast = RateLimiter.new(5, 3),
				Reload = RateLimiter.new(2, 2),
				Charge = RateLimiter.new(10, 4),
				Select = RateLimiter.new(2, 2),
				Spend = RateLimiter.new(5, 3),
			},
		}
		states[player] = state
	end
	return state
end

local function publish(player: Player, state: State, t: number)
	local function set(name: string, value: any)
		if state.Published[name] ~= value then
			state.Published[name] = value
			player:SetAttribute(name, value)
		end
	end
	set("Personaje", state.CharacterId)
	local charges = state.Kit:Charges()
	for slot = 1, 3 do
		set(`ListoEn{slot}`, Common.ReadyAt(charges[slot], t))
	end
	local ranks = state.Kit:Ranks()
	for slot = 1, 3 do
		set(`Rango{slot}`, ranks[slot])
	end
	-- Niveles de las mejoras de arma de la partida (Mejora<Tipo>), para el menú de la estación.
	for _, kind in UpgradeType.Order do
		set(`Mejora{kind}`, state.Kit:UpgradeLevel(kind))
	end
	state.Kit:Publish(t, set)
end

-- Los atributos del kit anterior que el nuevo no publica se borran (Municion1 de Alucard, Furia de Guts...).
local function clearPublished(player: Player, state: State)
	for name in state.Published do
		player:SetAttribute(name, nil)
	end
	table.clear(state.Published)
end

-- La partida empezó, el jugador está de pie y el kit no lo bloquea (la niebla de Alucard).
local function canAct(player: Player, state: State, t: number): boolean
	return RoundService.IsStarted() and not PlayerLife.IsDown(player) and state.Kit:CanAct(t)
end

local function optionalVector(value: any): boolean
	return value == nil or RateLimiter.IsFiniteVector(value)
end

local function onFire(player: Player, origin: any, direction: any, enemyId: any)
	local state = stateOf(player)
	if state == nil or not state.Limits.Fire:Allow(os.clock()) then
		return
	end
	if
		not RateLimiter.IsFiniteVector(origin)
		or not RateLimiter.IsFiniteVector(direction)
		or not RateLimiter.IsEnemyId(enemyId)
	then
		return
	end
	local t = Common.Now()
	if canAct(player, state, t) then
		state.Kit:Fire(t, origin, direction, enemyId)
		publish(player, state, t)
	end
end

local function onReload(player: Player)
	local state = stateOf(player)
	if state == nil or not state.Limits.Reload:Allow(os.clock()) then
		return
	end
	local t = Common.Now()
	if not PlayerLife.IsDown(player) and state.Kit:CanAct(t) then
		state.Kit:Reload(t)
		publish(player, state, t)
	end
end

local CHARGE_PHASES = { begin = true, release = true, cancel = true }

local function onCharge(player: Player, phase: any, origin: any, direction: any, point: any)
	local state = stateOf(player)
	if state == nil or not state.Limits.Charge:Allow(os.clock()) then
		return
	end
	if
		type(phase) ~= "string"
		or not CHARGE_PHASES[phase]
		or not optionalVector(origin)
		or not optionalVector(direction)
		or not optionalVector(point)
	then
		return
	end
	local t = Common.Now()
	-- Cancelar siempre se puede (soltar el clic al caer o al terminar la partida).
	if phase == "cancel" or canAct(player, state, t) then
		state.Kit:Charge(t, phase, origin, direction, point)
		publish(player, state, t)
	end
end

local function onCast(player: Player, slot: any, origin: any, direction: any, target: any)
	local state = stateOf(player)
	if state == nil or not state.Limits.Cast:Allow(os.clock()) or not RateLimiter.IsSlot(slot) then
		return
	end
	if not optionalVector(origin) or not optionalVector(direction) then
		return
	end
	if target ~= nil and not RateLimiter.IsEnemyId(target) and not RateLimiter.IsFiniteVector(target) then
		return
	end
	local t = Common.Now()
	if canAct(player, state, t) then
		state.Kit:Cast(t, slot, origin, direction, target)
		publish(player, state, t)
	end
end

-- Cambia el kit de un jugador (tecla C): solo antes de la partida o en el Game Over, a un personaje que tenga.
local function onSelect(player: Player, id: any)
	local state = stateOf(player)
	if state == nil or not state.Limits.Select:Allow(os.clock()) then
		return
	end
	local data = PlayerData.Get(player)
	if not isPlayable(data, id) or id == state.CharacterId then
		return
	end
	if RoundService.IsStarted() and not RoundService.IsOver() then
		return
	end
	state.Kit:Stop("switch")
	clearPublished(player, state)
	RunProgress.Reset(player) -- el personaje nuevo empieza la partida en nivel 1
	data.selectedCharacter = id
	state.CharacterId = id
	state.Kit = buildKit(player, id)
	publish(player, state, Common.Now())
	if #PlayerCombat.PlayersWith("guts") == 0 then
		Souls.Clear()
	end
end

-- Subir Q, E, F (1 a 3) o el sangrado ("bleed") con un punto de nivel de partida: en cualquier fase salvo el Game
-- Over (también en plena ronda, con Ctrl+Q/E/F o el "+" táctil, decisión del usuario), de pie.
local function onSpend(player: Player, target: any)
	local state = stateOf(player)
	if state == nil or not state.Limits.Spend:Allow(os.clock()) then
		return
	end
	if RoundService.IsOver() or PlayerLife.IsDown(player) then
		return
	end
	RunProgress.TrySpend(player, target, state.CharacterId)
end

local function step(dt: number)
	local t = Common.Now()
	for player, state in states do
		state.Kit:Step(t, dt)
		publish(player, state, t)
	end
	Souls.Step()
end

-- Rehace el estado de todos (cargas llenas, nada en curso) al reiniciar la partida.
local function resetAll()
	RunProgress.ResetAll() -- antes de rehacer los kits: empiezan con los rangos de una partida nueva
	for player, state in states do
		state.Kit:Stop("reset")
		state.Kit = buildKit(player, state.CharacterId)
	end
	Souls.Clear()
	PlayerLife.ResetAll()
end

-- Jugadores de pie con cualquier personaje (cobran el oro de cada muerte).
function PlayerCombat.Standing(): { Player }
	local out = {}
	for player in states do
		if not PlayerLife.IsDown(player) then
			table.insert(out, player)
		end
	end
	return out
end

-- El kit del jugador (la estación de mejoras mira su arma y sus niveles), o nil si todavía no cargó.
function PlayerCombat.KitOf(player: Player): any?
	local state = states[player]
	return if state then state.Kit else nil
end

-- Sube una mejora del arma del jugador (sin cobrar: cobra la estación) y la publica.
function PlayerCombat.UpgradeKit(player: Player, kind: string): boolean
	local state = states[player]
	if state == nil or not state.Kit:Upgrade(kind) then
		return false
	end
	publish(player, state, Common.Now())
	return true
end

-- Jugadores de pie con ese personaje (las almas de Guts).
function PlayerCombat.PlayersWith(characterId: string): { Player }
	local out = {}
	for player, state in states do
		if state.CharacterId == characterId and not PlayerLife.IsDown(player) then
			table.insert(out, player)
		end
	end
	return out
end

function PlayerCombat.Start()
	Remotes.Get("Fire").OnServerEvent:Connect(onFire)
	Remotes.Get("Reload").OnServerEvent:Connect(onReload)
	Remotes.Get("CastAbility").OnServerEvent:Connect(onCast)
	Remotes.Get("Charge").OnServerEvent:Connect(onCharge)
	Remotes.Get("SelectCharacter").OnServerEvent:Connect(onSelect)
	Remotes.Get("SpendAbilityPoint").OnServerEvent:Connect(onSpend)
	RunProgress.RanksChanged:Connect(function(player: Player)
		local state = states[player]
		if state then
			local ranks, bleedLevel = ranksOf(player)
			state.Kit:SetRanks(ranks, bleedLevel)
			publish(player, state, Common.Now())
		end
	end)
	EnemyService.PlayerHit:Connect(function(player: Player, damage: number)
		PlayerLife.Damage(player, damage)
	end)
	PlayerLife.Downed:Connect(function(player: Player)
		local state = states[player]
		if state then
			state.Kit:Stop("downed")
		end
	end)
	Souls.SetGutsPlayers(function()
		return PlayerCombat.PlayersWith("guts")
	end)
	Souls.Start()
	RoundService.Restarted:Connect(resetAll)
	Players.PlayerRemoving:Connect(function(player)
		local state = states[player]
		if state then
			state.Kit:Stop("switch")
		end
		states[player] = nil
	end)
	PlayerData.Loaded:Connect(function(player: Player)
		stateOf(player)
	end)
	for _, player in Players:GetPlayers() do -- los que cargaron su perfil antes de que esto arrancara
		stateOf(player)
	end
	RunService.Heartbeat:Connect(step)
end

return PlayerCombat
