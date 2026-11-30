--!strict
-- Tope de peticiones por segundo (cubeta de fichas) y validación de los tipos que llegan por los RemoteEvents.
-- Nuevo en Roblox, no viene de Unity: el servidor no puede confiar en lo que manda el cliente.

local RateLimiter = {}
RateLimiter.__index = RateLimiter

export type RateLimiter = typeof(setmetatable(
	{} :: {
		_perSecond: number,
		_burst: number,
		_tokens: number,
		_last: number?,
	},
	RateLimiter
))

-- `perSecond` peticiones por segundo sostenidas, con hasta `burst` seguidas.
function RateLimiter.new(perSecond: number, burst: number): RateLimiter
	return setmetatable(
		{ _perSecond = perSecond, _burst = burst, _tokens = burst, _last = nil :: number? },
		RateLimiter
	)
end

-- True si la petición en `now` (segundos) entra en el tope; la cuenta.
function RateLimiter.Allow(self: RateLimiter, now: number): boolean
	local last = self._last
	if last ~= nil and now > last then
		self._tokens = math.min(self._burst, self._tokens + (now - last) * self._perSecond)
	end
	self._last = if last == nil then now else math.max(last, now)
	if self._tokens >= 1 - 1e-9 then
		self._tokens -= 1
		return true
	end
	return false
end

local function finite(n: number): boolean
	return n == n and n ~= math.huge and n ~= -math.huge
end

local function isInteger(value: any, min: number, max: number): boolean
	return type(value) == "number" and finite(value) and value % 1 == 0 and value >= min and value <= max
end

function RateLimiter.IsFiniteVector(value: any): boolean
	return typeof(value) == "Vector3" and finite(value.X) and finite(value.Y) and finite(value.Z)
end

-- Casilla de habilidad: 1 (Q), 2 (E) o 3 (F).
function RateLimiter.IsSlot(value: any): boolean
	return isInteger(value, 1, 3)
end

-- Id de red de un enemigo (el de HordeSnapshot, u16 sin el 0) o nil ("no le di a nadie").
function RateLimiter.IsEnemyId(value: any): boolean
	return value == nil or isInteger(value, 1, 65535)
end

return RateLimiter
