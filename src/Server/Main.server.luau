local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameInfo = require(ReplicatedStorage.Shared.GameInfo)
local PlayerData = require(script.Parent.Save.PlayerData)
local RoundService = require(script.Parent.Round.RoundService)
local PlayerLife = require(script.Parent.Combat.PlayerLife)
local PlayerCombat = require(script.Parent.Combat.PlayerCombat)
local Gold = require(script.Parent.Economy.Gold)
local UpgradeStation = require(script.Parent.Economy.UpgradeStation)

PlayerData.Start()
RoundService.Start()
PlayerLife.Start()
PlayerCombat.Start()
Gold.SetStanding(PlayerCombat.Standing)
Gold.Start()
UpgradeStation.Start()
RoundService.SetSummaryExtras(function(player: Player)
	return { gold = Gold.Earned(player), upgrades = UpgradeStation.Purchases(player) }
end)

print(`[Server] {GameInfo.Name} v{GameInfo.Version} iniciado`)
