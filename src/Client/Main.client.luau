local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameInfo = require(ReplicatedStorage.Shared.GameInfo)

print(`[Client] {GameInfo.Name} v{GameInfo.Version} iniciado`)
