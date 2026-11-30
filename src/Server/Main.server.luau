local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameInfo = require(ReplicatedStorage.Shared.GameInfo)
local PlayerData = require(script.Parent.Save.PlayerData)
local RoundService = require(script.Parent.Round.RoundService)
local PlayerLife = require(script.Parent.Combat.PlayerLife)
local PlayerCombat = require(script.Parent.Combat.PlayerCombat)

PlayerData.Start()
RoundService.Start()
PlayerLife.Start()
PlayerCombat.Start()

print(`[Server] {GameInfo.Name} v{GameInfo.Version} iniciado`)
