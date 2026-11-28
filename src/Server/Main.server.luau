local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameInfo = require(ReplicatedStorage.Shared.GameInfo)
local PlayerData = require(script.Parent.Save.PlayerData)

PlayerData.Start()

print(`[Server] {GameInfo.Name} v{GameInfo.Version} iniciado`)
