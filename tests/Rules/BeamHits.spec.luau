-- A quién toca un rayo que atraviesa: los que entran en su grosor, del más cercano al más lejano. De PiercingBeam.cs
-- (Unity), que hace un SphereCast más un OverlapSphere en el origen (los pegados al bastón también cuentan).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local BeamHits = require(ReplicatedStorage.Shared.Rules.BeamHits)

local forward = Vector3.new(0, 0, 1)

describe("BeamHits", function()
	it("toca a los que están en la línea, del más cercano al más lejano", function()
		local points = { Vector3.new(0, 0, 9), Vector3.new(0, 0, 2), Vector3.new(0, 0, 5) }
		local hits = BeamHits.Along(Vector3.zero, forward, 20, 0.5, points, { 0.5, 0.5, 0.5 })
		expect(hits).toEqual({ 2, 3, 1 })
	end)

	it("el grosor del rayo y el radio del cuerpo se suman", function()
		local points = { Vector3.new(1.2, 0, 5), Vector3.new(0.9, 0, 5) }
		local hits = BeamHits.Along(Vector3.zero, forward, 20, 0.5, points, { 0.5, 0.5 })
		expect(hits).toEqual({ 2 })
	end)

	it("no toca lo que está detrás del origen salvo que ya lo toque", function()
		local points = { Vector3.new(0, 0, -3), Vector3.new(0, 0, -0.5) }
		local hits = BeamHits.Along(Vector3.zero, forward, 20, 0.5, points, { 0.5, 0.5 })
		expect(hits).toEqual({ 2 })
	end)

	it("no pasa del largo del rayo (la pared lo corta)", function()
		local points = { Vector3.new(0, 0, 3), Vector3.new(0, 0, 12) }
		local hits = BeamHits.Along(Vector3.zero, forward, 10, 0.5, points, { 0.5, 0.5 })
		expect(hits).toEqual({ 1 })
	end)

	it("una dirección nula no toca a nadie", function()
		local hits = BeamHits.Along(Vector3.zero, Vector3.zero, 10, 0.5, { Vector3.new(0, 0, 1) }, { 0.5 })
		expect(hits).toEqual({})
	end)
end)
