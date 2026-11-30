local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameInfo = require(ReplicatedStorage.Shared.GameInfo)
local HordeRenderer = require(script.Parent.HordeRenderer)
local ProjectileRenderer = require(script.Parent.ProjectileRenderer)
local Input = require(script.Parent.Input)
local CameraController = require(script.Parent.CameraController)
local Combat = require(script.Parent.Combat)
local DebugHud = require(script.Parent.UI.DebugHud)

Input.Start()
CameraController.Start()
HordeRenderer.Start()
ProjectileRenderer.Start()
Combat.Start()
DebugHud.Start()

print(`[Client] {GameInfo.Name} v{GameInfo.Version} iniciado`)
