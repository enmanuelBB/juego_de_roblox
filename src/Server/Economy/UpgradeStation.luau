--!strict
-- Estación de mejoras de arma (fase 6, proyecto 1): una pieza del mapa junto al portón con un ProximityPrompt, usable
-- en cualquier momento (opción a del usuario). El cliente abre el menú y pide BuyUpgrade(kind); aquí se valida todo y
-- se cobra con el oro de la partida. Sigue a UpgradeStation.cs, WeaponState.TryUpgrade y Shooting.BuyUpgrade de Unity
-- (en Unity solo antes de la primera oleada y con dinero permanente; en Roblox el oro es de la partida, D65).
-- Atributo `MejorasCompradas` del jugador (para el resumen); vuelve a 0 al reiniciar.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WeaponDefinition = require(Shared.Data.WeaponDefinition)
local UpgradeStat = require(Shared.Data.UpgradeStat)
local UpgradePreview = require(Shared.Rules.UpgradePreview)
local RateLimiter = require(Shared.Rules.RateLimiter)
local Remotes = require(Shared.Net.Remotes)

local Server = script.Parent.Parent
local RoundService = require(Server.Round.RoundService)
local PlayerCombat = require(Server.Combat.PlayerCombat)
local PlayerLife = require(Server.Combat.PlayerLife)
local Aim = require(Server.Combat.Aim)
local Gold = require(script.Parent.Gold)

local UpgradeStation = {}

UpgradeStation.PartName = "BLOCKOUT_EstacionMejoras"
UpgradeStation.DistanceMargin = 4 -- studs sobre MaxActivationDistance (retraso de la red)

local purchases: { [Player]: number } = {}
local limiters: { [Player]: RateLimiter.RateLimiter } = {}
local warned = false

local function station(): (BasePart?, ProximityPrompt?)
	local blockout = workspace:FindFirstChild("Blockout")
	local part = blockout and blockout:FindFirstChild(UpgradeStation.PartName)
	if part == nil or not part:IsA("BasePart") then
		if not warned then
			warned = true
			warn(
				`[Estación] Falta workspace.Blockout.{UpgradeStation.PartName} en el mapa: no se pueden comprar mejoras`
			)
		end
		return nil, nil
	end
	return part, part:FindFirstChildOfClass("ProximityPrompt")
end

function UpgradeStation.Purchases(player: Player): number
	return purchases[player] or 0
end

local function setPurchases(player: Player, count: number)
	purchases[player] = count
	player:SetAttribute("MejorasCompradas", count)
end

-- True si el jugador está lo bastante cerca de la estación para usarla.
local function inReach(player: Player, part: BasePart, prompt: ProximityPrompt?): boolean
	local root = Aim.Root(player)
	if root == nil then
		return false
	end
	local reach = (if prompt then prompt.MaxActivationDistance else 10) + UpgradeStation.DistanceMargin
	return (root.Position - part.Position).Magnitude <= reach + math.max(part.Size.X, part.Size.Z) / 2
end

local function onBuy(player: Player, kind: any)
	local limiter = limiters[player] or RateLimiter.new(5, 3)
	limiters[player] = limiter
	if not limiter:Allow(os.clock()) or type(kind) ~= "string" then
		return
	end
	local kit = PlayerCombat.KitOf(player)
	local part, prompt = station()
	if kit == nil or part == nil or PlayerLife.IsDown(player) or not inReach(player, part, prompt) then
		return
	end
	local weapon = kit:Weapon()
	if not table.find(UpgradePreview.Kinds(weapon), kind :: any) then
		return -- el arma no tiene esa mejora (Sangrado con la espada, o un tipo inventado)
	end
	local level = kit:UpgradeLevel(kind)
	local stat = WeaponDefinition.GetUpgrade(weapon, kind :: any)
	if level >= stat.maxLevel then
		return
	end
	local price = UpgradeStat.PriceAt(stat, level)
	if not Gold.TrySpend(player, price) then
		return
	end
	if PlayerCombat.UpgradeKit(player, kind) then
		setPurchases(player, UpgradeStation.Purchases(player) + 1)
	else
		Gold.Refund(player, price) -- no debería pasar: se devuelve lo cobrado
	end
end

function UpgradeStation.Start()
	station()
	Remotes.Get("BuyUpgrade").OnServerEvent:Connect(onBuy)
	RoundService.Restarted:Connect(function()
		for _, player in Players:GetPlayers() do
			setPurchases(player, 0)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		purchases[player] = nil
		limiters[player] = nil
	end)
end

return UpgradeStation
