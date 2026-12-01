-- Traducido del comportamiento de las pistolas de Assets/Scripts/Gameplay/Player/Shooting.cs (Update y Reload) (Unity).
-- En Unity no tenía tests propios (vivía en un MonoBehaviour con corrutinas); aquí el tiempo entra como parámetro.
-- Números de la Pistola: fireRate 0,2 s, reloadTime 1,5 s, ammoFillPoint 0,7, 2 cañones de 12.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local PistolState = require(ReplicatedStorage.Shared.Rules.PistolState)

local function pistol()
	return PistolState.new(0.2, 1.5, 0.7, 2, 12)
end

local function emptyAt(p: PistolState.PistolState, start: number): number
	local t = start
	for _ = 1, 24 do
		local ok = p:TryFire(t)
		expect(ok).toBe(true)
		t += 0.2
	end
	return t
end

describe("PistolState", function()
	it("dispara y espera la cadencia", function()
		local p = pistol()
		local ok1, barrel1 = p:TryFire(0)
		expect(ok1).toBe(true)
		expect(barrel1).toBe(1)
		expect((p:TryFire(0.1))).toBe(false)
		local ok3, barrel3 = p:TryFire(0.2)
		expect(ok3).toBe(true)
		expect(barrel3).toBe(2)
	end)

	it("con tolerancia acepta un poco antes", function()
		local p = pistol()
		p:TryFire(0)
		expect((p:TryFire(0.17, 0.05))).toBe(true)
	end)

	it("vaciar los 24 dispara la recarga sola", function()
		local p = pistol()
		local t = emptyAt(p, 0)
		expect((p:TryFire(t))).toBe(false)
		expect(p:IsReloading()).toBe(true)
	end)

	it("el cargador se llena en el 70% y la recarga termina al 100%", function()
		local p = pistol()
		p:TryFire(0)
		expect(p:TryReload(10)).toBe(true)
		p:Update(11.04)
		expect(p:Magazines():AmmoOf(1)).toBe(11)
		p:Update(11.06)
		expect(p:Magazines():AmmoOf(1)).toBe(12)
		expect(p:Magazines():AmmoOf(2)).toBe(12)
		expect(p:IsReloading()).toBe(true)
		p:Update(11.5)
		expect(p:IsReloading()).toBe(false)
	end)

	it("no dispara recargando", function()
		local p = pistol()
		p:TryFire(0)
		p:TryReload(1)
		expect((p:TryFire(1.2))).toBe(false)
	end)

	it("no recarga lleno ni dos veces", function()
		local p = pistol()
		expect(p:TryReload(0)).toBe(false)
		p:TryFire(0)
		expect(p:TryReload(1)).toBe(true)
		expect(p:TryReload(1)).toBe(false)
	end)

	it(
		"recargar y disparar a la vez con los cargadores vacíos no deja balas negativas ni dos recargas",
		function()
			for _, reloadFirst in { true, false } do
				local p = pistol()
				local t = emptyAt(p, 0)
				if reloadFirst then
					expect(p:TryReload(t)).toBe(true)
					expect((p:TryFire(t))).toBe(false)
				else
					expect((p:TryFire(t))).toBe(false)
					expect(p:TryReload(t)).toBe(false) -- ya empezó la recarga al disparar vacío
				end
				expect(p:Magazines():AmmoOf(1)).toBe(0)
				expect(p:Magazines():AmmoOf(2)).toBe(0)
				expect(p:IsReloading()).toBe(true)
				p:Update(t + 1.5)
				expect(p:Magazines():Total()).toBe(24)
				expect(p:IsReloading()).toBe(false)
			end
		end
	)

	-- Fase 6: la mejora de cadencia o de recarga se compra en plena partida (estación de mejoras).
	it("cambiar los tiempos con una mejora no toca las balas que quedan", function()
		local p = pistol()
		p:TryFire(0)
		p:TryFire(0.2)
		p:TryFire(0.4)
		p:SetTimes(0.1, 1)
		expect(p:Magazines():Total()).toBe(21)
		expect((p:TryFire(0.51))).toBe(true) -- con la cadencia nueva ya puede; con la vieja haría falta 0,6
	end)

	it("cambiar los tiempos en plena recarga la termina con la recarga nueva", function()
		local p = pistol()
		p:TryFire(0)
		p:TryReload(10)
		p:SetTimes(0.2, 1)
		p:Update(11)
		expect(p:IsReloading()).toBe(false)
		expect(p:Magazines():Total()).toBe(24)
	end)
end)
