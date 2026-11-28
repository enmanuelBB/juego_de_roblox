local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameInfo = require(ReplicatedStorage.Shared.GameInfo)

print(`[Server] {GameInfo.Name} v{GameInfo.Version} iniciado`)
