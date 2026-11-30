--!strict
-- Dibuja la horda que simula el servidor (Server/Enemies/EnemyService) como bloques simples, interpolando entre los
-- paquetes que llegan a 15 Hz (HordeSnapshot). Provisional, sin diseño (fase 3): bloques de color por tipo.
-- `Visible()` da dónde está dibujado cada enemigo este cuadro, para apuntarle (Client/Combat): el cliente dispara
-- contra lo que ve y el servidor lo revisa.
-- Mide en atributos del jugador local: HordaClienteFps, HordaClienteDibujoMs y HordaClienteDibujados.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared.Data.GameData)
local EnemyDefinition = require(Shared.Data.EnemyDefinition)
local HordeSnapshot = require(Shared.Net.HordeSnapshot)
local Remotes = require(Shared.Net.Remotes)
local Units = require(Shared.Util.Units)

local HordeRenderer = {}

export type Target = { Position: Vector3, Radius: number }

type Look = { Size: Vector3, Radius: number, Color: Color3 }
type Drawn = { Part: BasePart, Kind: number, Current: Vector3, Target: Vector3, Seen: number }

local PALETTE = {
	Color3.fromRGB(200, 70, 70),
	Color3.fromRGB(220, 160, 60),
	Color3.fromRGB(90, 160, 220),
	Color3.fromRGB(150, 90, 200),
	Color3.fromRGB(90, 200, 120),
	Color3.fromRGB(230, 230, 230),
}

local looks: { Look } = {}
local drawn: { [number]: Drawn } = {}
local pool: { BasePart } = {}
local visible: { [number]: Target } = {}
local floorY = 1
local folder: Folder

-- Posiciones dibujadas este cuadro: id de red → centro y radio de impacto (studs).
function HordeRenderer.Visible(): { [number]: Target }
	return visible
end

local function loadLooks()
	local raw = ReplicatedStorage:GetAttribute("HordaTipos")
	if type(raw) ~= "string" then
		return
	end
	for index, id in HttpService:JSONDecode(raw) do
		local data = GameData.Enemy(id)
		if data then
			local size = EnemyDefinition.BodySizeMeters(data)
			looks[index] = {
				Size = Vector3.new(Units.ToStuds(size.X), Units.ToStuds(size.Y), Units.ToStuds(size.Z)),
				Radius = Units.ToStuds(EnemyDefinition.HitRadiusMeters(data)),
				Color = PALETTE[(index - 1) % #PALETTE + 1],
			}
		end
	end
end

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

local function release(d: Drawn)
	d.Part.Transparency = 1
	table.insert(pool, d.Part)
end

local function apply(entries: { HordeSnapshot.Entry }, frame: number)
	for _, e in entries do
		local look = looks[e.Kind]
		if look == nil then
			loadLooks() -- llegó un tipo nuevo antes que el atributo: se reintenta
			look = looks[e.Kind]
		end
		if look then
			-- El servidor ya suma la altura de vuelo al apilado (Lift).
			local position = Vector3.new(e.X, floorY + look.Size.Y / 2 + e.Lift, e.Z)
			local d = drawn[e.Id]
			if d == nil or d.Kind ~= e.Kind then
				if d then
					release(d)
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
	end
	for id, d in drawn do -- los que ya no vienen (murieron) se guardan para reutilizar
		if d.Seen ~= frame then
			release(d)
			drawn[id] = nil
			visible[id] = nil
		end
	end
end

function HordeRenderer.Start()
	local player = Players.LocalPlayer
	local blockout = workspace:WaitForChild("Blockout")
	local ground = blockout:WaitForChild("BLOCKOUT_Suelo")
	if ground:IsA("BasePart") then
		floorY = ground.Position.Y + ground.Size.Y / 2
	end

	folder = Instance.new("Folder")
	folder.Name = "Horda"
	folder.Parent = workspace

	loadLooks()
	ReplicatedStorage:GetAttributeChangedSignal("HordaTipos"):Connect(loadLooks)

	local pending: { [number]: { parts: number, got: number, entries: { HordeSnapshot.Entry } } } = {}
	local lastApplied: number? = nil
	Remotes.HordeSnapshot().OnClientEvent:Connect(function(packet: buffer)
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
			-- El envío no confiable puede llegar desordenado: un cuadro más viejo que el último se descarta.
			if HordeSnapshot.IsNewer(header.Frame, lastApplied) then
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
		for id, d in drawn do
			d.Current = d.Current:Lerp(d.Target, alpha)
			table.insert(parts, d.Part)
			table.insert(cframes, CFrame.new(d.Current))
			local look = looks[d.Kind]
			local target = visible[id]
			if target then
				target.Position = d.Current
			else
				visible[id] = { Position = d.Current, Radius = if look then look.Radius else 2.8 }
			end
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
end

return HordeRenderer
