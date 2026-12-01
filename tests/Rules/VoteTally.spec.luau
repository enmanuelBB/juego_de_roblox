-- Votaciones del ritmo de la partida (fase 6, proyecto 2, decisión del usuario): "Empezar partida" y "Listo" para
-- saltar la pausa necesitan el voto de todos los que cuentan. Cada jugador vota una vez y puede quitar su voto.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local VoteTally = require(ReplicatedStorage.Shared.Rules.VoteTally)

describe("VoteTally", function()
	it("dos de tres no completan la votación y tres de tres sí", function()
		local votes = VoteTally.new()
		votes:Set("a", true)
		votes:Set("b", true)
		expect(votes:Count({ "a", "b", "c" })).toBe(2)
		expect(votes:Complete({ "a", "b", "c" })).toBe(false)
		votes:Set("c", true)
		expect(votes:Complete({ "a", "b", "c" })).toBe(true)
	end)

	it("votar dos veces cambia el voto: lo quita", function()
		local votes = VoteTally.new()
		votes:Toggle("a")
		expect(votes:Has("a")).toBe(true)
		votes:Toggle("a")
		expect(votes:Has("a")).toBe(false)
	end)

	it("si se va uno que no votó, los demás ya completan", function()
		local votes = VoteTally.new()
		votes:Set("a", true)
		votes:Set("b", true)
		votes:Remove("c")
		expect(votes:Complete({ "a", "b" })).toBe(true)
	end)

	it("solo cuentan los votos de los que pueden votar ahora", function()
		local votes = VoteTally.new()
		votes:Set("caido", true)
		votes:Set("a", true)
		expect(votes:Count({ "a", "b" })).toBe(1)
	end)

	it("sin nadie que vote no se completa", function()
		expect(VoteTally.new():Complete({})).toBe(false)
	end)

	it("limpiar borra todos los votos", function()
		local votes = VoteTally.new()
		votes:Set("a", true)
		votes:Clear()
		expect(votes:Has("a")).toBe(false)
	end)
end)
