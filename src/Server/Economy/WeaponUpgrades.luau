--!strict
-- Mejoras de arma de la partida (fase 6). Proyecto 1: estación junto al portón. Proyecto 2 (decisión del usuario del
-- 2026-12-01): sin mesa, en el panel de Mejoras que aparece en pantalla, y **solo en la pausa entre rondas**. El
-- cliente pide BuyUpgrade(kind); aquí se valida todo y se cobra con el oro de la partida. Sigue a
-- WeaponState.TryUpgrade y Shooting.BuyUpgrade de Unity (allí con dinero permanente y antes de la primera oleada).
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
local Gold = require(script.Parent.Gold)

local WeaponUpgrades = {}

local purchases: { [Player]: number } = {}
local limiters: { [Player]: RateLimiter.RateLimiter } = {}

function WeaponUpgrades.Purchases(player: Player): number
	return purchases[player] or 0
end

local function setPurchases(player: Player, count: number)
	purchases[player] = count
	player:SetAttribute("MejorasCompradas", count)
end

local function onBuy(player: Player, kind: any)
	local limiter = limiters[player] or RateLimiter.new(5, 3)
	limiters[player] = limiter
	if not limiter:Allow(os.clock()) or type(kind) ~= "string" then
		return
	end
	local kit = PlayerCombat.KitOf(player)
	if kit == nil or not RoundService.IsBreak() or PlayerLife.IsDown(player) then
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
		setPurchases(player, WeaponUpgrades.Purchases(player) + 1)
	else
		Gold.Refund(player, price) -- no debería pasar: se devuelve lo cobrado
	end
end

function WeaponUpgrades.Start()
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

return WeaponUpgrades
