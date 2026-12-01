--!strict
-- Cargas de una habilidad: se pueden lanzar varias veces seguidas y se recuperan de una en una, cada
-- `rechargeSeconds`. Con una sola carga se comporta como el enfriamiento de siempre (AbilityCooldown).
-- El tiempo se pasa desde fuera para poder probarlo.
-- Traducido de Assets/Scripts/Core/Data/AbilityCharges.cs (Unity).

local AbilityCharges = {}
AbilityCharges.__index = AbilityCharges

export type AbilityCharges = typeof(setmetatable(
	{} :: {
		_max: number,
		_recharge: number,
		_charges: number,
		_rechargeAt: number,
	},
	AbilityCharges
))

function AbilityCharges.new(): AbilityCharges
	return setmetatable({ _max = 1, _recharge = 1, _charges = 1, _rechargeAt = 0 }, AbilityCharges)
end

function AbilityCharges.Max(self: AbilityCharges): number
	return self._max
end

-- Lleva las cargas al día: suma las que se recuperaron desde la última consulta.
local function refresh(self: AbilityCharges, now: number)
	if self._charges >= self._max then
		return
	end

	if self._recharge <= 0 then
		self._charges = self._max -- sin tiempo de recarga, vuelven todas al instante (evita un bucle sin fin)
		return
	end

	while self._charges < self._max and now >= self._rechargeAt do
		self._charges += 1
		self._rechargeAt += self._recharge
	end
end

-- Cambia el máximo y el tiempo de recarga y deja todas las cargas llenas.
function AbilityCharges.Configure(
	self: AbilityCharges,
	maxCharges: number,
	rechargeSeconds: number,
	now: number
)
	self._max = math.max(1, maxCharges)
	self._recharge = math.max(0, rechargeSeconds)
	self:Reset(now)
end

function AbilityCharges.Reset(self: AbilityCharges, now: number)
	self._charges = self._max
	self._rechargeAt = now
end

-- Gasta una carga. False si no queda ninguna.
function AbilityCharges.TryUse(self: AbilityCharges, now: number): boolean
	refresh(self, now)
	if self._charges <= 0 then
		return false
	end

	-- El temporizador de recarga arranca al salir del estado "lleno"; usar otra carga no lo reinicia.
	if self._charges == self._max then
		self._rechargeAt = now + self._recharge
	end
	self._charges -= 1
	return true
end

function AbilityCharges.Available(self: AbilityCharges, now: number): number
	refresh(self, now)
	return self._charges
end

-- Segundos que faltan para recuperar la próxima carga (0 si están todas).
function AbilityCharges.RechargeRemaining(self: AbilityCharges, now: number): number
	refresh(self, now)
	return if self._charges >= self._max then 0 else math.max(0, self._rechargeAt - now)
end

-- Cuándo se puede volver a lanzar, para el HUD: con alguna carga disponible, ahora (o al terminar la pausa corta
-- entre lanzamientos, `earliestCast`); sin cargas, cuando vuelve la próxima.
function AbilityCharges.ReadyAt(self: AbilityCharges, now: number, earliestCast: number): number
	return if self:Available(now) > 0 then math.max(now, earliestCast) else now + self:RechargeRemaining(now)
end

-- Cambia el tiempo de recarga sin llenar las cargas (la mejora "Maná" del bastón baja el enfriamiento del rayo en
-- plena partida). La recarga en curso termina cuando iba a terminar; las siguientes usan el tiempo nuevo.
function AbilityCharges.SetRecharge(self: AbilityCharges, rechargeSeconds: number)
	self._recharge = math.max(0, rechargeSeconds)
end

-- Adelanta la recarga en curso `seconds` segundos (la definitiva de la maga acelera sus otras habilidades).
-- No hace nada si están todas las cargas.
function AbilityCharges.SpeedUp(self: AbilityCharges, seconds: number)
	if self._charges >= self._max or seconds <= 0 then
		return
	end

	self._rechargeAt -= seconds
end

return AbilityCharges
