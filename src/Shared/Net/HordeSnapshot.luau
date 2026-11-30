--!strict
-- Empaqueta las posiciones de la horda para mandarlas del servidor al cliente por un UnreliableRemoteEvent (que acepta
-- hasta 1000 bytes por envío). 8 bytes por enemigo: id (u16), tipo (u8), X y Z (i16, 0,1 stud de precisión) y altura de
-- apilado (u8, 0,2 stud). Si no caben en un paquete se reparten en varios; cada uno lleva el número de cuadro y de
-- parte, y el cliente solo usa un cuadro cuando le llegaron todas sus partes (un envío no confiable se puede perder).
-- Prototipo de la horda (fase 2); no viene de Unity.

export type Entry = {
	Id: number, -- 1 a 65535
	Kind: number, -- índice del tipo de enemigo, 0 a 255
	X: number, -- studs
	Z: number, -- studs
	Lift: number, -- altura de apilado, studs
}

export type Header = { Frame: number, Part: number, Parts: number }

local HordeSnapshot = {}

local HEADER_BYTES = 6 -- u16 cuadro, u8 parte, u8 partes, u16 cantidad
local ENTRY_BYTES = 8
local POSITION_SCALE = 10 -- 0,1 stud
local LIFT_SCALE = 5 -- 0,2 stud

HordeSnapshot.MaxBytes = 1000
HordeSnapshot.PerPacket = (HordeSnapshot.MaxBytes - HEADER_BYTES) // ENTRY_BYTES
HordeSnapshot.MaxCoordinate = 32767 / POSITION_SCALE
HordeSnapshot.MaxLift = 255 / LIFT_SCALE

local function quantize(value: number, scale: number, min: number, max: number): number
	if value ~= value then -- NaN
		return 0
	end
	return math.clamp(math.round(value * scale), min, max)
end

-- Uno o más paquetes con todas las entradas. `frame` (0 a 65535) numera el cuadro.
function HordeSnapshot.Encode(entries: { Entry }, frame: number?): { buffer }
	local per = HordeSnapshot.PerPacket
	local parts = math.max(1, math.ceil(#entries / per))
	local packets: { buffer } = {}
	for part = 1, parts do
		local first = (part - 1) * per + 1
		local last = math.min(#entries, part * per)
		local count = math.max(0, last - first + 1)
		local packet = buffer.create(HEADER_BYTES + count * ENTRY_BYTES)
		buffer.writeu16(packet, 0, (frame or 0) % 65536)
		buffer.writeu8(packet, 2, part)
		buffer.writeu8(packet, 3, parts)
		buffer.writeu16(packet, 4, count)
		for i = 0, count - 1 do
			local e = entries[first + i]
			local offset = HEADER_BYTES + i * ENTRY_BYTES
			buffer.writeu16(packet, offset, math.clamp(e.Id, 0, 65535))
			buffer.writeu8(packet, offset + 2, math.clamp(e.Kind, 0, 255))
			buffer.writei16(packet, offset + 3, quantize(e.X, POSITION_SCALE, -32767, 32767))
			buffer.writei16(packet, offset + 5, quantize(e.Z, POSITION_SCALE, -32767, 32767))
			buffer.writeu8(packet, offset + 7, quantize(e.Lift, LIFT_SCALE, 0, 255))
		end
		table.insert(packets, packet)
	end
	return packets
end

function HordeSnapshot.ReadHeader(packet: buffer): Header?
	if buffer.len(packet) < HEADER_BYTES then
		return nil
	end
	return {
		Frame = buffer.readu16(packet, 0),
		Part = buffer.readu8(packet, 2),
		Parts = buffer.readu8(packet, 3),
	}
end

-- Las entradas de un paquete. Un paquete mal formado (más corto de lo que dice) devuelve lo que se pudo leer.
function HordeSnapshot.Decode(packet: buffer): { Entry }
	local entries: { Entry } = {}
	if buffer.len(packet) < HEADER_BYTES then
		return entries
	end
	local count = math.min(buffer.readu16(packet, 4), (buffer.len(packet) - HEADER_BYTES) // ENTRY_BYTES)
	for i = 0, count - 1 do
		local offset = HEADER_BYTES + i * ENTRY_BYTES
		table.insert(entries, {
			Id = buffer.readu16(packet, offset),
			Kind = buffer.readu8(packet, offset + 2),
			X = buffer.readi16(packet, offset + 3) / POSITION_SCALE,
			Z = buffer.readi16(packet, offset + 5) / POSITION_SCALE,
			Lift = buffer.readu8(packet, offset + 7) / LIFT_SCALE,
		})
	end
	return entries
end

-- Si el cuadro `frame` es posterior a `last` (nil: no se aplicó ninguno). El número de cuadro es u16 y da la vuelta;
-- un envío no confiable puede llegar desordenado, y un cuadro viejo no se debe aplicar sobre uno nuevo.
function HordeSnapshot.IsNewer(frame: number, last: number?): boolean
	if last == nil then
		return true
	end
	local ahead = (frame - last) % 65536
	return ahead > 0 and ahead < 32768
end

return HordeSnapshot
