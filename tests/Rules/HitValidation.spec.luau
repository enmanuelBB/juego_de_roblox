-- Nuevo en Roblox (no viene de Unity): el servidor revisa el impacto que dice el cliente (diseño de la fase 3,
-- opción 1). Distancias en studs.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local HitValidation = require(ReplicatedStorage.Shared.Rules.HitValidation)

local HEAD = Vector3.new(0, 5, 0)
local TARGET = Vector3.new(0, 5, 30)

local function input(overrides: { [string]: any }?): HitValidation.Input
	local base: { [string]: any } = {
		Origin = HEAD,
		Direction = Vector3.new(0, 0, 1),
		Head = HEAD,
		Target = TARGET,
		Radius = 2,
		Range = 100,
	}
	if overrides then
		for key, value in overrides do
			base[key] = value
		end
	end
	return base :: any
end

describe("HitValidation", function()
	it("acepta un disparo derecho al enemigo desde la cabeza", function()
		expect(HitValidation.Check(input())).toBe(true)
	end)

	it("rechaza un origen lejos de la cabeza", function()
		local ok, reason = HitValidation.Check(input({ Origin = Vector3.new(9, 5, 0) }))
		expect(ok).toBe(false)
		expect(reason).toBe("origen")
	end)

	it("rechaza un enemigo fuera del alcance", function()
		local ok, reason = HitValidation.Check(input({ Range = 20 }))
		expect(ok).toBe(false)
		expect(reason).toBe("alcance")
	end)

	it("el alcance tiene margen por el retraso y el radio del enemigo", function()
		-- 30 ≤ 26 + LagMargin (4) + radio (2)
		expect(HitValidation.Check(input({ Range = 26 }))).toBe(true)
	end)

	it("rechaza un disparo que pasa lejos del enemigo", function()
		-- a 45° pasa a ~21 studs del centro
		local ok, reason = HitValidation.Check(input({ Direction = Vector3.new(1, 0, 1) }))
		expect(ok).toBe(false)
		expect(reason).toBe("apunte")
	end)

	it("acepta un disparo que pasa a 5 studs del centro (radio 2 + margen 4)", function()
		expect(HitValidation.Check(input({ Direction = Vector3.new(5, 0, 30) }))).toBe(true)
	end)

	it("rechaza una dirección NaN o cero", function()
		local nan = 0 / 0
		local ok1, reason1 = HitValidation.Check(input({ Direction = Vector3.new(nan, 0, 1) }))
		expect(ok1).toBe(false)
		expect(reason1).toBe("direccion")
		local ok2, reason2 = HitValidation.Check(input({ Direction = Vector3.zero }))
		expect(ok2).toBe(false)
		expect(reason2).toBe("direccion")
	end)

	it("rechaza un origen infinito", function()
		local ok, reason = HitValidation.Check(input({ Origin = Vector3.new(math.huge, 5, 0) }))
		expect(ok).toBe(false)
		expect(reason).toBe("origen")
	end)

	describe("AimStartDistance", function()
		it("es lo que avanza el rayo de la cámara hasta quedar a la altura de la cabeza", function()
			local camera = Vector3.new(0, 5, -10)
			expect(HitValidation.AimStartDistance(camera, Vector3.new(0, 0, 1), HEAD)).toBe(10)
		end)

		it("es 0 si la cabeza queda detrás de la cámara (primera persona)", function()
			expect(HitValidation.AimStartDistance(Vector3.new(0, 5, 1), Vector3.new(0, 0, 1), HEAD)).toBe(0)
		end)

		it("un enemigo entre la cámara y el personaje queda antes de ese punto y no cuenta", function()
			local camera = Vector3.new(0, 5, -10)
			local behind = Vector3.new(0, 5, -5) -- detrás del personaje, delante de la cámara
			local start = HitValidation.AimStartDistance(camera, Vector3.new(0, 0, 1), HEAD)
			expect((behind - camera).Magnitude < start).toBe(true)
		end)
	end)
end)
