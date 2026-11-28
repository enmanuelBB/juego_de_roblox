--!strict
-- Carga del rayo de la maga: se mantiene el clic y la fracción sube de 0 a 1 en `seconds`. Al soltar se obtiene la
-- fracción y la carga se reinicia. El reloj lo mueve quien la usa.
-- Traducido de Assets/Scripts/Core/Data/ZoltraakCharge.cs (Unity). (El nombre del archivo es el interno de Unity;
-- el nombre visible de la habilidad será propio.)

local Mathf = require(script.Parent.Parent.Util.Mathf)

local ZoltraakCharge = {}
ZoltraakCharge.__index = ZoltraakCharge

export type ZoltraakCharge = typeof(setmetatable(
	{} :: {
		_chargeSeconds: number,
		_held: number,
		_charging: boolean,
	},
	ZoltraakCharge
))

function ZoltraakCharge.new(): ZoltraakCharge
	return setmetatable({ _chargeSeconds = 1, _held = 0, _charging = false }, ZoltraakCharge)
end

function ZoltraakCharge.IsCharging(self: ZoltraakCharge): boolean
	return self._charging
end

function ZoltraakCharge.Fraction(self: ZoltraakCharge): number
	return Mathf.Clamp01(self._held / self._chargeSeconds)
end

function ZoltraakCharge.Begin(self: ZoltraakCharge, seconds: number)
	self._chargeSeconds = math.max(0.01, seconds)
	self._held = 0
	self._charging = true
end

function ZoltraakCharge.Tick(self: ZoltraakCharge, deltaTime: number)
	if self._charging then
		self._held += deltaTime
	end
end

-- Suelta la carga: devuelve la fracción alcanzada (0 si no se estaba cargando) y se reinicia.
function ZoltraakCharge.Release(self: ZoltraakCharge): number
	local fraction = if self._charging then self:Fraction() else 0
	self:Cancel()
	return fraction
end

function ZoltraakCharge.Cancel(self: ZoltraakCharge)
	self._charging = false
	self._held = 0
end

return ZoltraakCharge
