--!strict
-- HUD de prueba de la fase 3: texto plano, sin diseño. Lee los atributos que publica el servidor (del jugador y de
-- workspace). Se reemplaza por la UI de verdad en la fase 6.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Root = require(script.Parent.Root)

local DebugHud = {}

local NAMES = { "Q", "E", "F" }

local function number(instance: Instance, name: string): number
	local value = instance:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

local function text(player: Player): string
	local now = workspace:GetServerTimeNow()
	local lines = {}

	local character = player:GetAttribute("Personaje")
	table.insert(lines, `{tostring(character)}   (C: cambiar antes de empezar o en el Game Over)`)
	if character == "alucard" then
		local ammo = `Balas {number(player, "Municion1")} | {number(player, "Municion2")}`
		if player:GetAttribute("Recargando") == true then
			ammo ..= "  (recargando)"
		end
		table.insert(lines, ammo)
	elseif character == "guts" then
		table.insert(lines, `Furia {math.floor(number(player, "Furia"))} / {number(player, "FuriaMax")}`)
	elseif character == "maga" then
		local mana = `Maná {number(player, "Mana")} / {number(player, "ManaMax")}`
		local since = number(player, "CargandoDesde")
		if since > 0 then
			mana ..= `   cargando {string.format("%.1f", now - since)} s`
		end
		table.insert(lines, mana)
	end

	local abilities = {}
	for slot, key in NAMES do
		local rank = number(player, `Rango{slot}`)
		local label
		if rank < 1 then
			label = `{key}: -`
		else
			local wait = number(player, `ListoEn{slot}`) - now
			label = if wait > 0 then `{key}{rank}: {string.format("%.1f", wait)}s` else `{key}{rank}: lista`
		end
		table.insert(abilities, label)
	end
	table.insert(lines, table.concat(abilities, "   "))

	local state = {}
	if player:GetAttribute("Niebla") == true then
		table.insert(state, "NIEBLA")
	end
	if player:GetAttribute("Definitiva") == true then
		table.insert(state, "RÍO DE SANGRE")
	end
	if player:GetAttribute("Armadura") == true then
		table.insert(state, "ARMADURA")
	end
	if player:GetAttribute("Embistiendo") == true then
		table.insert(state, "EMBESTIDA")
	end
	if player:GetAttribute("Campo") == true then
		table.insert(state, "CAMPO")
	end
	if player:GetAttribute("Pulso") == true then
		table.insert(state, "PULSO")
	end
	if #state > 0 then
		table.insert(lines, table.concat(state, "  "))
	end

	table.insert(lines, `Vida {number(player, "Vida")} / {number(player, "VidaMax")}`)
	if player:GetAttribute("Caido") == true then
		table.insert(
			lines,
			`CAÍDO — revivir {math.floor(number(player, "ReviveProgreso") * 100)}% (un compañero en el círculo)`
		)
	end

	table.insert(lines, `Portón {number(workspace, "PortonVida")} / {number(workspace, "PortonVidaMax")}`)
	table.insert(
		lines,
		`{tostring(workspace:GetAttribute("Modo"))} · {tostring(workspace:GetAttribute("Zona"))}   Ronda {number(
			workspace,
			"Ronda"
		)}   Enemigos {number(workspace, "EnemigosVivos")}`
	)
	local overtime = workspace:GetAttribute("TiempoExtra")
	if type(overtime) == "number" then
		table.insert(lines, `TIEMPO EXTRA {overtime} s`)
	end

	local boss = workspace:GetAttribute("JefeNombre")
	if type(boss) == "string" then
		local bossState = workspace:GetAttribute("JefeEstado")
		local suffix = if type(bossState) == "string" and bossState ~= "" then `  ({bossState})` else ""
		table.insert(
			lines,
			`JEFE {boss}: {number(workspace, "JefeVida")} / {number(workspace, "JefeVidaMax")}{suffix}`
		)
	end

	return table.concat(lines, "\n")
end

function DebugHud.Start()
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "HudDePrueba"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local label = Instance.new("TextLabel")
	label.Name = "Texto"
	label.BackgroundTransparency = 0.5
	label.BackgroundColor3 = Color3.new(0, 0, 0)
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Top
	label.Font = Enum.Font.Code
	label.TextSize = 16
	label.AutomaticSize = Enum.AutomaticSize.XY
	label.Position = UDim2.fromOffset(16, 140) -- debajo de la barra de arriba (fase 6)
	label.Parent = gui

	local crosshair = Instance.new("TextLabel")
	crosshair.Name = "Mira"
	crosshair.BackgroundTransparency = 1
	crosshair.Text = "+"
	crosshair.TextColor3 = Color3.new(1, 1, 1)
	crosshair.TextSize = 24
	crosshair.AnchorPoint = Vector2.new(0.5, 0.5)
	crosshair.Position = UDim2.fromScale(0.5, 0.5)
	crosshair.Size = UDim2.fromOffset(24, 24)
	crosshair.Parent = gui

	RunService.RenderStepped:Connect(function()
		label.Text = text(player)
		crosshair.Visible = not Root.AnyMenuOpen() -- con un menú abierto la mira estorba
	end)
end

return DebugHud
