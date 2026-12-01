-- Traducido de Assets/Tests/EditMode/AbilityChargesTests.cs (Unity).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local AbilityCharges = require(ReplicatedStorage.Shared.Rules.AbilityCharges)

local function make(max: number, recharge: number, now: number?)
	local charges = AbilityCharges.new()
	charges:Configure(max, recharge, now or 0)
	return charges
end

describe("AbilityCharges", function()
	it("con una carga se comporta como el enfriamiento de siempre", function()
		local c = make(1, 8)

		expect(c:TryUse(0)).toBe(true)
		expect(c:TryUse(1)).toBe(false)
		expect(c:TryUse(7.9)).toBe(false)
		expect(c:TryUse(8)).toBe(true)
	end)

	it("con tres cargas permite tres usos seguidos y después bloquea", function()
		local c = make(3, 8)

		expect(c:TryUse(0)).toBe(true)
		expect(c:TryUse(0.5)).toBe(true)
		expect(c:TryUse(1)).toBe(true)
		expect(c:TryUse(1.5)).toBe(false)
	end)

	it("la recarga devuelve las cargas de a una", function()
		local c = make(3, 8)
		c:TryUse(0)
		c:TryUse(0)
		c:TryUse(0)

		expect(c:Available(7.9)).toBe(0)
		expect(c:Available(8)).toBe(1)
		expect(c:Available(16)).toBe(2)
		expect(c:Available(24)).toBe(3)
	end)

	it("las cargas nunca pasan del máximo", function()
		local c = make(2, 5)

		expect(c:Available(1000)).toBe(2)
		c:TryUse(1000)
		expect(c:Available(1000)).toBe(1)
		expect(c:Available(1005)).toBe(2)
		expect(c:Available(5000)).toBe(2)
	end)

	it("RechargeRemaining es cero con todas las cargas y cuenta hacia atrás si falta alguna", function()
		local c = make(2, 10)
		expect(c:RechargeRemaining(0)).toBeCloseTo(0, 4)

		c:TryUse(0)
		expect(c:RechargeRemaining(0)).toBeCloseTo(10, 4)
		expect(c:RechargeRemaining(6)).toBeCloseTo(4, 4)
	end)

	it("usar una carga mientras recarga no reinicia el temporizador", function()
		local c = make(2, 10)
		c:TryUse(0) -- empieza a recargar: lista a los 10 s
		c:TryUse(4) -- segundo uso: no reinicia el temporizador

		expect(c:Available(9.9)).toBe(0)
		expect(c:Available(10)).toBe(1)
	end)

	it("Configure con menos de una carga cuenta como una", function()
		local c = make(0, 5)

		expect(c:Max()).toBe(1)
		expect(c:TryUse(0)).toBe(true)
		expect(c:TryUse(0)).toBe(false)
	end)

	it("Configure con recarga cero no se queda en un bucle sin fin", function()
		local c = make(3, 0)
		c:TryUse(0)
		c:TryUse(0)
		c:TryUse(0)

		expect(function()
			c:Available(100)
		end).never.toThrow()
		expect(c:Available(100) <= 3).toBe(true)
	end)

	it("Configure empieza lleno y reconfigurar vuelve a llenar", function()
		local c = make(2, 5)
		c:TryUse(0)
		c:TryUse(0)

		c:Configure(3, 5, 1)

		expect(c:Available(1)).toBe(3)
	end)

	it("Reset devuelve todas las cargas", function()
		local c = make(2, 5)
		c:TryUse(0)
		c:TryUse(0)

		c:Reset(1)

		expect(c:Available(1)).toBe(2)
	end)

	-- Cazador (E de Guts): varias muertes de una salva pueden adelantar más que una recarga entera.
	it("adelantar más que la recarga devuelve cargas, pero nunca más que el máximo", function()
		local c = make(2, 7)
		c:TryUse(0)
		c:TryUse(0)

		c:SpeedUp(20)

		expect(c:Available(0)).toBe(2)
		expect(c:RechargeRemaining(0)).toBeCloseTo(0, 4)
	end)

	-- El HUD: con una carga disponible la casilla está lista (tras la pausa corta entre lanzamientos), no en enfriamiento.
	it("ReadyAt con una carga disponible es ahora o la pausa corta, no la recarga", function()
		local c = make(2, 7)
		c:TryUse(0)

		expect(c:ReadyAt(1, 0.35)).toBeCloseTo(1, 4) -- ya pasó la pausa corta: lista ahora
		expect(c:ReadyAt(0.1, 0.35)).toBeCloseTo(0.35, 4) -- todavía en la pausa corta
	end)

	it("ReadyAt sin cargas es cuando vuelve la próxima", function()
		local c = make(2, 7)
		c:TryUse(0)
		c:TryUse(0)

		expect(c:ReadyAt(1, 0.35)).toBeCloseTo(7, 4)
	end)

	it("SpeedUp con todas las cargas llenas no hace nada", function()
		local c = make(2, 7)

		c:SpeedUp(5)

		expect(c:Available(0)).toBe(2)
		expect(c:RechargeRemaining(0)).toBeCloseTo(0, 4)
		c:TryUse(0)
		expect(c:RechargeRemaining(0)).toBeCloseTo(7, 4) -- el adelanto con las cargas llenas no se guarda
	end)

	-- Fase 6: la mejora "Maná" del bastón baja el enfriamiento del rayo en plena partida (BuyUpgrade de Unity).
	it("SetRecharge cambia la recarga sin llenar las cargas y la que está en curso termina igual", function()
		local c = make(1, 10)
		c:TryUse(0)

		c:SetRecharge(5)

		expect(c:Available(1)).toBe(0)
		expect(c:Available(10)).toBe(1)
		c:TryUse(10)
		expect(c:RechargeRemaining(10)).toBeCloseTo(5, 4) -- la siguiente ya usa la recarga nueva
	end)
end)
