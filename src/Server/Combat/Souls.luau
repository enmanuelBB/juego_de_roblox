--!strict
-- Almas de Guts en el servidor (fase 5). Sigue a SoulSpawner.cs y SoulPickup.cs de Unity sin el árbol, con las
-- decisiones de cooperativo de D68: aparece un alma donde muere cada enemigo si hay al menos un Guts de pie en la
-- partida, y solo un Guts puede recogerla (si la alcanzan dos, se la lleva el más cercano). Cura según la vida máxima
-- de quien la recoge (SoulRules). Son esferas ancladas en workspace.Almas, así que todos las ven sin remotes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared.Data.GameData)
local EnemyDefinition = require(Shared.Data.EnemyDefinition)
local SoulRules = require(Shared.Rules.SoulRules)
local Units = require(Shared.Util.Units)

local Server = script.Parent.Parent
local EnemyService = require(Server.Enemies.EnemyService)
local PlayerLife = require(script.Parent.PlayerLife)
local Aim = require(script.Parent.Aim)

local Souls = {}

local HOVER_HEIGHT = 0.6 -- metros sobre el centro del enemigo (SoulPickup.HoverHeight)
local SOUL_SCALE = 0.35 -- metros (SoulSpawner.SoulScale)
local BOSS_SOUL_SCALE = 0.7

type Soul = { Part: Part, Boss: boolean, ExpiresAt: number }

local souls: { Soul } = {}
local gutsPlayers: () -> { Player } = function()
	return {}
end

local function folder(): Instance
	local existing = workspace:FindFirstChild("Almas")
	if existing then
		return existing
	end
	local created = Instance.new("Folder")
	created.Name = "Almas"
	created.Parent = workspace
	return created
end

local function guts()
	return GameData.Character("guts")
end

local function spawnSoul(position: Vector3, boss: boolean)
	local size = Units.ToStuds(if boss then BOSS_SOUL_SCALE else SOUL_SCALE)
	local part = Instance.new("Part")
	part.Name = "Alma"
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.one * size
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = Color3.new(0.45, 0.8, 1)
	part.Position = position + Vector3.new(0, Units.ToStuds(HOVER_HEIGHT), 0)
	part.Parent = folder()
	table.insert(souls, { Part = part, Boss = boss, ExpiresAt = os.clock() + guts().soulLifetime })
end

-- Quién recoge las almas: los Guts de pie de la partida (PlayerCombat se lo pasa).
function Souls.SetGutsPlayers(fn: () -> { Player })
	gutsPlayers = fn
end

-- Cada paso: caducan, y cada una va al Guts de pie más cercano que la tenga al alcance.
function Souls.Step()
	if #souls == 0 then
		return
	end
	local character = guts()
	local reach = Units.ToStuds(character.soulPickupRadius)
	local collectors = gutsPlayers()
	local now = os.clock()
	for i = #souls, 1, -1 do
		local soul = souls[i]
		local taker: Player? = nil
		local best = math.huge
		for _, player in collectors do
			local root = Aim.Root(player)
			if root and SoulRules.IsWithinReach(root.Position, soul.Part.Position, reach) then
				local distance = (root.Position - soul.Part.Position).Magnitude
				if distance < best then
					best = distance
					taker = player
				end
			end
		end
		if taker then
			local max = (taker:GetAttribute("VidaMax") :: number?) or character.maxHealth
			PlayerLife.Heal(
				taker,
				SoulRules.HealAmount(max, character.soulHealFraction, soul.Boss, character.soulBossMultiplier)
			)
		end
		if taker or now >= soul.ExpiresAt then
			soul.Part:Destroy()
			table.remove(souls, i)
		end
	end
end

-- Borra todas (reiniciar la partida, o cuando ya no queda ningún Guts).
function Souls.Clear()
	for _, soul in souls do
		soul.Part:Destroy()
	end
	table.clear(souls)
end

function Souls.Start()
	EnemyService.Died:Connect(function(_id: number, def: any, position: Vector3)
		if #gutsPlayers() > 0 and position then
			spawnSoul(position, EnemyDefinition.IsBoss(def))
		end
	end)
end

return Souls
