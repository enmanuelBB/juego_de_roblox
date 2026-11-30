--!strict
-- Vida del jugador, caído y revivir (fase 3). Solo el servidor cambia la vida.
-- La vida vive en los atributos del jugador (`Vida`, `VidaMax`) y no en el Humanoid: el estado del Humanoid lo manda
-- el cliente dueño del personaje y con vida 0 Roblox lo mata y lo desarma, algo que el servidor no puede impedir.
-- El Humanoid se deja siempre lleno y sin regeneración.
-- Caído (ReviveRules, decisión del usuario 2026-11-29): con 0 queda en el suelo (atributo `Caido`), quieto, los
-- enemigos lo ignoran y aparece un círculo; otro jugador dentro del círculo lo revive (`ReviveProgreso` 0-1). Si nadie
-- lo revive a tiempo, o si juega solo, reaparece con la vida llena en el SpawnLocation (delante del portón).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared.Data.GameData)
local ReviveRules = require(Shared.Rules.ReviveRules)
local Units = require(Shared.Util.Units)
local Mathf = require(Shared.Util.Mathf)

local PlayerLife = {}

PlayerLife.CharacterId = "alucard" -- fase 3: solo Alucard

type Life = {
	Downed: ReviveRules.Downed?,
	Respawning: boolean, -- esperando el personaje nuevo: sigue caído (los enemigos lo ignoran) hasta CharacterAdded
	Circle: BasePart?,
	Invulnerable: boolean,
	SpeedMultiplier: number,
}

local lives: { [Player]: Life } = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function character()
	return GameData.Character(PlayerLife.CharacterId)
end

local function lifeOf(player: Player): Life
	local life = lives[player]
	if life == nil then
		life = { Downed = nil, Respawning = false, Circle = nil, Invulnerable = false, SpeedMultiplier = 1 }
		lives[player] = life
	end
	return life
end

local function humanoidOf(player: Player): Humanoid?
	local model = player.Character
	return if model then model:FindFirstChildOfClass("Humanoid") else nil
end

local function rootOf(player: Player): BasePart?
	local model = player.Character
	local root = model and model:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function applySpeed(player: Player)
	local humanoid = humanoidOf(player)
	if humanoid == nil then
		return
	end
	local life = lifeOf(player)
	if life.Downed then
		humanoid.WalkSpeed = 0
		humanoid.JumpHeight = 0
	else
		humanoid.WalkSpeed = Units.ToStuds(character().moveSpeed) * life.SpeedMultiplier
		humanoid.JumpHeight = 7.2 -- el de Roblox por defecto
	end
end

local function clearDowned(player: Player)
	local life = lifeOf(player)
	life.Downed = nil
	life.Respawning = false
	if life.Circle then
		life.Circle:Destroy()
		life.Circle = nil
	end
	player:SetAttribute("Caido", false)
	player:SetAttribute("ReviveProgreso", 0)
	applySpeed(player)
end

local function fullHealth(player: Player)
	local max = character().maxHealth
	player:SetAttribute("VidaMax", max)
	player:SetAttribute("Vida", max)
end

local function setupCharacter(player: Player, model: Model)
	local humanoid = model:WaitForChild("Humanoid") :: Humanoid
	local regen = model:FindFirstChild("Health") -- script de regeneración que Roblox mete en cada personaje
	if regen then
		regen:Destroy()
	end
	humanoid.BreakJointsOnDeath = false
	humanoid.MaxHealth = math.huge
	humanoid.Health = math.huge
	clearDowned(player)
	fullHealth(player)
end

function PlayerLife.IsDown(player: Player): boolean
	return lifeOf(player).Downed ~= nil
end

function PlayerLife.SetInvulnerable(player: Player, on: boolean)
	lifeOf(player).Invulnerable = on
end

function PlayerLife.SetSpeedMultiplier(player: Player, multiplier: number)
	lifeOf(player).SpeedMultiplier = multiplier
	applySpeed(player)
end

function PlayerLife.Heal(player: Player, amount: number)
	if amount <= 0 or PlayerLife.IsDown(player) then
		return
	end
	local max = (player:GetAttribute("VidaMax") :: number?) or character().maxHealth
	local current = (player:GetAttribute("Vida") :: number?) or max
	player:SetAttribute("Vida", math.min(max, current + amount))
end

local function goDown(player: Player)
	local life = lifeOf(player)
	local solo = #Players:GetPlayers() <= 1
	life.Downed = ReviveRules.new(now(), solo)
	player:SetAttribute("Caido", true)
	player:SetAttribute("ReviveProgreso", 0)
	applySpeed(player)

	local root = rootOf(player)
	if root then
		local radius = Units.ToStuds(ReviveRules.CircleRadius)
		local circle = Instance.new("Part")
		circle.Name = "CirculoRevivir"
		circle.Shape = Enum.PartType.Cylinder
		circle.Size = Vector3.new(0.2, radius * 2, radius * 2)
		circle.CFrame = CFrame.new(root.Position - Vector3.new(0, 2.8, 0)) * CFrame.Angles(0, 0, math.rad(90))
		circle.Anchored = true
		circle.CanCollide = false
		circle.CanQuery = false
		circle.CanTouch = false
		circle.Transparency = 0.5
		circle.Color = Color3.fromRGB(255, 220, 80)
		circle.Parent = workspace
		life.Circle = circle
	end
end

function PlayerLife.Damage(player: Player, amount: number)
	local life = lifeOf(player)
	if amount <= 0 or life.Invulnerable or life.Downed then
		return
	end
	local current = (player:GetAttribute("Vida") :: number?) or character().maxHealth
	local after = math.max(0, current - amount)
	player:SetAttribute("Vida", after)
	if after <= 0 then
		goDown(player)
	end
end

-- Vuelve a dejar a todos de pie y con la vida llena (reiniciar la partida).
function PlayerLife.ResetAll()
	for _, player in Players:GetPlayers() do
		local life = lifeOf(player)
		life.Invulnerable = false
		life.SpeedMultiplier = 1
		clearDowned(player)
		fullHealth(player)
	end
end

local function step(dt: number)
	local t = now()
	for player, life in lives do
		local downed = life.Downed
		if downed and not life.Respawning then
			local root = rootOf(player)
			local helper = false
			if root then
				local reach = Units.ToStuds(ReviveRules.CircleRadius)
				for _, other in Players:GetPlayers() do
					local otherRoot = rootOf(other)
					if other ~= player and not PlayerLife.IsDown(other) and otherRoot then
						local offset = Mathf.Flat(otherRoot.Position - root.Position)
						if offset.Magnitude <= reach then
							helper = true
							break
						end
					end
				end
			end
			downed:Advance(dt, helper)
			player:SetAttribute("ReviveProgreso", downed:Progress())
			if downed:IsRevived() then
				local max = (player:GetAttribute("VidaMax") :: number?) or character().maxHealth
				clearDowned(player)
				player:SetAttribute(
					"Vida",
					math.max(1, Mathf.RoundToInt(max * ReviveRules.ReviveHealthFraction))
				)
			elseif downed:ShouldRespawn(t) then
				-- Sigue caído mientras carga el personaje nuevo; CharacterAdded (setupCharacter) lo levanta con la vida
				-- llena. Si la carga falla, se vuelve a intentar en el próximo paso.
				life.Respawning = true
				task.spawn(function()
					local ok = pcall(player.LoadCharacterAsync, player)
					if not ok and lives[player] == life then
						life.Respawning = false
					end
				end)
			end
		end
	end
end

function PlayerLife.Start()
	local function onPlayer(player: Player)
		lifeOf(player)
		player.CharacterAdded:Connect(function(model)
			setupCharacter(player, model)
		end)
		if player.Character then
			task.spawn(setupCharacter, player, player.Character)
		end
	end
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerAdded:Connect(onPlayer)
	Players.PlayerRemoving:Connect(function(player)
		local life = lives[player]
		if life and life.Circle then
			life.Circle:Destroy()
		end
		lives[player] = nil
	end)
	RunService.Heartbeat:Connect(step)
end

return PlayerLife
