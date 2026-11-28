-- Traducido de Assets/Tests/EditMode/BurnStateTests.cs (Unity).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local BurnState = require(ReplicatedStorage.Shared.Rules.BurnState)

local function run(burn, total: number, step: number): number
	local ticks = 0
	local t = 0
	while t < total - 1e-4 do
		ticks += burn:Advance(step)
		t += step
	end
	return ticks
end

describe("BurnState", function()
	it("no quema al empezar", function()
		local burn = BurnState.new()

		expect(burn:IsBurning()).toBe(false)
		expect(burn:Advance(1)).toBe(0)
	end)

	it("cuatro segundos, cada medio segundo, dan ocho ticks y después para", function()
		local burn = BurnState.new()
		burn:Apply(4, 9, 0.5)

		expect(burn:IsBurning()).toBe(true)
		expect(run(burn, 6, 0.1)).toBe(8)
		expect(burn:IsBurning()).toBe(false)
	end)

	it("un solo paso grande da los mismos ticks", function()
		local burn = BurnState.new()
		burn:Apply(4, 9, 0.5)

		expect(burn:Advance(10)).toBe(8)
		expect(burn:IsBurning()).toBe(false)
	end)

	it("no hay tick antes del primer intervalo", function()
		local burn = BurnState.new()
		burn:Apply(4, 9, 0.5)

		expect(burn:Advance(0.4)).toBe(0)
		expect(burn:Advance(0.1)).toBe(1)
	end)

	it("volver a aplicarla renueva la duración", function()
		local burn = BurnState.new()
		burn:Apply(4, 9, 0.5)
		burn:Advance(3) -- quedan 1 s
		burn:Apply(4, 9, 0.5) -- vuelve a 4 s

		expect(run(burn, 6, 0.1)).toBe(8)
	end)

	it("volver a aplicarla conserva el mayor daño por tick", function()
		local burn = BurnState.new()
		burn:Apply(4, 9, 0.5)
		burn:Apply(4, 18, 0.5)
		expect(burn:DamagePerTick()).toBe(18)

		burn:Apply(4, 5, 0.5)
		expect(burn:DamagePerTick()).toBe(18) -- el menor no reemplaza al mayor
	end)

	it("volver a aplicarla no acorta una quemadura más larga", function()
		local burn = BurnState.new()
		burn:Apply(6, 9, 0.5)
		burn:Apply(2, 9, 0.5)

		expect(run(burn, 8, 0.1)).toBe(12)
	end)

	it("DamagePerTick se puede leer justo después de que termina", function()
		local burn = BurnState.new()
		burn:Apply(1, 7, 0.5)

		local ticks = burn:Advance(5)

		expect(ticks).toBe(2)
		expect(burn:IsBurning()).toBe(false)
		expect(burn:DamagePerTick()).toBe(7)
	end)

	it("una quemadura nueva después de terminar usa su propio daño", function()
		local burn = BurnState.new()
		burn:Apply(1, 18, 0.5)
		burn:Advance(5)
		burn:Apply(1, 5, 0.5)

		expect(burn:DamagePerTick()).toBe(5)
	end)

	it("aplicarla con valores inválidos no hace nada", function()
		local cases = { { 0, 9, 0.5 }, { -1, 9, 0.5 }, { 4, 0, 0.5 }, { 4, 9, 0 } }
		for _, case in cases do
			local burn = BurnState.new()
			burn:Apply(case[1], case[2], case[3])

			expect(burn:IsBurning()).toBe(false)
		end
	end)

	it("Clear apaga la quemadura", function()
		local burn = BurnState.new()
		burn:Apply(4, 9, 0.5)
		burn:Clear()

		expect(burn:IsBurning()).toBe(false)
		expect(burn:Advance(1)).toBe(0)
	end)

	it("un paso de tiempo cero o negativo no hace nada", function()
		local burn = BurnState.new()
		burn:Apply(4, 9, 0.5)

		expect(burn:Advance(0)).toBe(0)
		expect(burn:Advance(-1)).toBe(0)
		expect(burn:IsBurning()).toBe(true)
	end)
end)
