--!strict
-- PROTOTIPO DE LA HORDA (fase 2), lado del cliente: dibuja a los enemigos que simula el servidor
-- (Server/Horde/HordePrototype) como bloques simples, interpolando entre los paquetes que llegan a 15 Hz, y mide los
-- FPS. Solo corre en Studio y con `PrototipoHorda = true` en Workspace. Deja en atributos del jugador local:
-- HordaClienteFps (promedio de los últimos 2 s) y HordaClienteDibujoMs (tiempo de este script por cuadro).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

if not RunService:IsStudio() or workspace:GetAttribute("PrototipoHorda") ~= true then
	return
end

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared.Data.GameData)
local EnemyDefinition = require(Shared.Data.EnemyDefinition)
local HordeSnapshot = require(Shared.Net.HordeSnapshot)
local Units = require(Shared.Util.Units)

local remote = ReplicatedStorage:WaitForChild("HordaSnapshot") :: UnreliableRemoteEvent
local player = Players.LocalPlayer

local floorY = 1
local blockout = workspace:FindFirstChild("Blockout")
local ground = blockout and blockout:FindFirstChild("BLOCKOUT_Suelo")
if ground and ground:IsA("BasePart") then
	floorY = ground.Position.Y + ground.Size.Y / 2
end

-- Tipos de enemigo: tamaño, color y altura de vuelo.
type Look = { Size: Vector3, Color: Color3, Fly: number }
local looks: { Look } = {}
local PALETTE = {
	Color3.fromRGB(200, 70, 70),
	Color3.fromRGB(220, 160, 60),
	Color3.fromRGB(90, 160, 220),
	Color3.fromRGB(150, 90, 200),
	Color3.fromRGB(90, 200, 120),
	Color3.fromRGB(230, 230, 230),
}
local function loadLooks()
	local raw = ReplicatedStorage:GetAttribute("HordaTipos")
	while type(raw) ~= "string" do
		ReplicatedStorage:GetAttributeChangedSignal("HordaTipos"):Wait()
		raw = ReplicatedStorage:GetAttribute("HordaTipos")
	end
	for index, id in HttpService:JSONDecode(raw :: string) do
		local data = GameData.Enemy(id)
		local scale = if data.tier == "Boss" then 2 elseif data.tier == "MiniBoss" then 1.5 else 1
		looks[index] = {
			Size = Vector3.new(Units.ToStuds(1), Units.ToStuds(1.6), Units.ToStuds(1)) * scale,
			Color = PALETTE[(index - 1) % #PALETTE + 1],
			Fly = if EnemyDefinition.Flies(data) then Units.ToStuds(data.flyHeight) else 0,
		}
	end
end
loadLooks()

local folder = Instance.new("Folder")
folder.Name = "HordaPrototipo"
folder.Parent = workspace

type Drawn = { Part: BasePart, Kind: number, Current: Vector3, Target: Vector3, Seen: number }
local drawn: { [number]: Drawn } = {}
local pool: { BasePart } = {}

local function getPart(): BasePart
	local part = table.remove(pool)
	if part then
		return part
	end
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Parent = folder
	return p
end

-- Arma un cuadro completo con sus partes; solo se usa cuando llegaron todas.
local pending: { [number]: { parts: number, got: number, entries: { HordeSnapshot.Entry } } } = {}
local lastApplied = -1

local function apply(entries: { HordeSnapshot.Entry }, frame: number)
	for _, e in entries do
		local look = looks[e.Kind] or looks[1]
		local position = Vector3.new(e.X, floorY + look.Size.Y / 2 + e.Lift + look.Fly, e.Z)
		local d = drawn[e.Id]
		if d == nil or d.Kind ~= e.Kind then
			if d then
				d.Part.Transparency = 1
				table.insert(pool, d.Part)
			end
			local part = getPart()
			part.Size = look.Size
			part.Color = look.Color
			part.Transparency = 0
			d = { Part = part, Kind = e.Kind, Current = position, Target = position, Seen = frame }
			drawn[e.Id] = d
		end
		d.Target = position
		d.Seen = frame
	end
	for id, d in drawn do -- los que ya no vienen se guardan para reutilizar
		if d.Seen ~= frame then
			d.Part.Transparency = 1
			table.insert(pool, d.Part)
			drawn[id] = nil
		end
	end
end

remote.OnClientEvent:Connect(function(packet: buffer)
	if typeof(packet) ~= "buffer" then
		return
	end
	local header = HordeSnapshot.ReadHeader(packet)
	if header == nil then
		return
	end
	local entry = pending[header.Frame]
	if entry == nil then
		entry = { parts = header.Parts, got = 0, entries = {} }
		pending[header.Frame] = entry
	end
	entry.got += 1
	for _, e in HordeSnapshot.Decode(packet) do
		table.insert(entry.entries, e)
	end
	if entry.got >= entry.parts then
		pending[header.Frame] = nil
		if header.Frame ~= lastApplied then
			lastApplied = header.Frame
			apply(entry.entries, header.Frame)
		end
		for frame in pending do -- los cuadros viejos que quedaron a medias se descartan
			if (header.Frame - frame) % 65536 < 32768 then
				pending[frame] = nil
			end
		end
	end
end)

local parts: { BasePart } = {}
local cframes: { CFrame } = {}
local frames, elapsed, drawMs = 0, 0, 0

RunService.RenderStepped:Connect(function(dt: number)
	local start = os.clock()
	local alpha = 1 - math.exp(-12 * dt)
	table.clear(parts)
	table.clear(cframes)
	for _, d in drawn do
		d.Current = d.Current:Lerp(d.Target, alpha)
		table.insert(parts, d.Part)
		table.insert(cframes, CFrame.new(d.Current))
	end
	workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	drawMs += (os.clock() - start) * 1000

	frames += 1
	elapsed += dt
	if elapsed >= 2 then
		player:SetAttribute("HordaClienteFps", math.round(frames / elapsed))
		player:SetAttribute("HordaClienteDibujoMs", math.round(drawMs / frames * 100) / 100)
		player:SetAttribute("HordaClienteDibujados", #parts)
		frames, elapsed, drawMs = 0, 0, 0
	end
end)
