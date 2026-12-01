--!strict
-- Cámara del jugador (fase 3): tercera persona sobre el hombro, con el ratón bloqueado en el centro y el personaje
-- mirando hacia donde mira la cámara (como el bloqueo de mayúsculas de Roblox), o primera persona. `ToggleView` las
-- alterna, como CameraFollow en Unity. Usa la cámara de Roblox (Custom) y solo ajusta el desplazamiento, el zoom y la
-- rotación del personaje. En pantalla táctil no se bloquea el ratón (se gira arrastrando, como siempre).
-- Fase 6: con un menú abierto (UI/Root) se suelta el ratón y el personaje deja de girar con la cámara.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Root = require(script.Parent.UI.Root)

local CameraController = {}

CameraController.ShoulderOffset = Vector3.new(2, 1, 0) -- studs
CameraController.ThirdPersonZoom = 10 -- studs

local firstPerson = false

function CameraController.IsFirstPerson(): boolean
	return firstPerson
end

local function apply()
	local player = Players.LocalPlayer
	if firstPerson then
		player.CameraMode = Enum.CameraMode.LockFirstPerson
	else
		player.CameraMode = Enum.CameraMode.Classic
		player.CameraMinZoomDistance = CameraController.ThirdPersonZoom
		player.CameraMaxZoomDistance = CameraController.ThirdPersonZoom
	end
end

function CameraController.Toggle()
	firstPerson = not firstPerson
	apply()
end

function CameraController.Start()
	local player = Players.LocalPlayer
	apply()
	player.CharacterAdded:Connect(apply)

	RunService:BindToRenderStep("HombroAlucard", Enum.RenderPriority.Camera.Value + 1, function()
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if humanoid == nil or root == nil or not root:IsA("BasePart") then
			return
		end
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		if Root.AnyMenuOpen() then
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			UserInputService.MouseIconEnabled = true
			humanoid.AutoRotate = true
			return
		end
		if not touch then
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		end
		humanoid.CameraOffset = if firstPerson then Vector3.zero else CameraController.ShoulderOffset
		humanoid.AutoRotate = touch
		if not touch then
			-- el personaje gira con la cámara (solo el ángulo horizontal)
			local look = workspace.CurrentCamera.CFrame.LookVector
			local flat = Vector3.new(look.X, 0, look.Z)
			if flat.Magnitude > 1e-3 then
				root.CFrame = CFrame.lookAt(root.Position, root.Position + flat.Unit)
			end
		end
	end)
end

return CameraController
