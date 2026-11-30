-- Tests nuevos (no vienen de Unity): cómo se empaquetan las posiciones de la horda para mandarlas al cliente
-- (prototipo de la fase 2). Un UnreliableRemoteEvent acepta hasta 1000 bytes por envío.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local HordeSnapshot = require(ReplicatedStorage.Shared.Net.HordeSnapshot)

local function entry(id: number, x: number, z: number, lift: number?, kind: number?): HordeSnapshot.Entry
	return { Id = id, Kind = kind or 1, X = x, Z = z, Lift = lift or 0 }
end

describe("HordeSnapshot", function()
	it("ida y vuelta conserva los datos (con 0,1 stud de precisión)", function()
		local entries = { entry(1, 12.34, -98.76, 5.6, 3), entry(500, -104.9, 139.9, 0, 1) }
		local packets = HordeSnapshot.Encode(entries)
		expect(#packets).toBe(1)
		local decoded = HordeSnapshot.Decode(packets[1])
		expect(#decoded).toBe(2)
		expect(decoded[1].Id).toBe(1)
		expect(decoded[1].Kind).toBe(3)
		expect(decoded[1].X).toBeCloseTo(12.3, 1)
		expect(decoded[1].Z).toBeCloseTo(-98.8, 1)
		expect(decoded[1].Lift).toBeCloseTo(5.6, 1)
		expect(decoded[2].Id).toBe(500)
		expect(decoded[2].X).toBeCloseTo(-104.9, 1)
	end)

	it("ningún paquete pasa de 1000 bytes, aunque haya muchos enemigos", function()
		local entries = {}
		for i = 1, 400 do
			table.insert(entries, entry(i, i % 100, -i % 100))
		end
		local packets = HordeSnapshot.Encode(entries)
		local total = 0
		for _, packet in packets do
			expect(buffer.len(packet) <= 1000).toBe(true)
			total += #HordeSnapshot.Decode(packet)
		end
		expect(total).toBe(400)
	end)

	it("los valores fuera de rango se recortan en vez de romperse", function()
		local decoded = HordeSnapshot.Decode(HordeSnapshot.Encode({ entry(7, 99999, -99999, 999) })[1])
		expect(decoded[1].X <= HordeSnapshot.MaxCoordinate).toBe(true)
		expect(decoded[1].Z >= -HordeSnapshot.MaxCoordinate).toBe(true)
		expect(decoded[1].Lift <= HordeSnapshot.MaxLift).toBe(true)
	end)

	it("sin enemigos manda un paquete vacío (el cliente sabe que no queda ninguno)", function()
		local packets = HordeSnapshot.Encode({})
		expect(#packets).toBe(1)
		expect(#HordeSnapshot.Decode(packets[1])).toBe(0)
	end)

	describe("IsNewer", function()
		it("sin cuadro aplicado todavía, cualquiera es nuevo", function()
			expect(HordeSnapshot.IsNewer(5, nil)).toBe(true)
		end)

		it("un cuadro que llega después de uno más nuevo se descarta", function()
			expect(HordeSnapshot.IsNewer(101, 100)).toBe(true)
			expect(HordeSnapshot.IsNewer(100, 101)).toBe(false)
			expect(HordeSnapshot.IsNewer(100, 100)).toBe(false)
		end)

		it("da la vuelta en 65535", function()
			expect(HordeSnapshot.IsNewer(2, 65534)).toBe(true)
			expect(HordeSnapshot.IsNewer(65534, 2)).toBe(false)
		end)
	end)
end)
