--!strict
-- Cadencia y recarga de un arma con cargadores (las dos pistolas de Alucard).
-- Traducido de la parte de pistolas de Assets/Scripts/Gameplay/Player/Shooting.cs (Update y Reload) (Unity).
-- En Unity la recarga era una corrutina; aquí el tiempo entra siempre como parámetro (`now`, en segundos) y `Update`
-- avanza la recarga. Lo usan el servidor (la autoridad) y el cliente (para predecir).
-- Recarga: el cargador se llena en `fillPoint` (ammoFillPoint, 0,7) del tiempo de recarga, y recién al 100% se puede
-- volver a disparar, como en Unity.

local BarrelMagazines = require(script.Parent.BarrelMagazines)

local PistolState = {}
PistolState.__index = PistolState

export type PistolState = typeof(setmetatable(
	{} :: {
		_fireInterval: number,
		_reloadTime: number,
		_fillPoint: number,
		_magazines: BarrelMagazines.BarrelMagazines,
		_nextFire: number,
		_reloadStart: number?,
		_filled: boolean,
	},
	PistolState
))

function PistolState.new(
	fireInterval: number,
	reloadTime: number,
	fillPoint: number,
	barrels: number,
	magazineSize: number
): PistolState
	return setmetatable({
		_fireInterval = fireInterval,
		_reloadTime = reloadTime,
		_fillPoint = math.clamp(fillPoint, 0, 1),
		_magazines = BarrelMagazines.new(barrels, magazineSize),
		_nextFire = -math.huge,
		_reloadStart = nil :: number?,
		_filled = false,
	}, PistolState)
end

function PistolState.Magazines(self: PistolState): BarrelMagazines.BarrelMagazines
	return self._magazines
end

function PistolState.IsReloading(self: PistolState): boolean
	return self._reloadStart ~= nil
end

local function startReload(self: PistolState, now: number)
	self._reloadStart = now
	self._filled = false
end

-- Empieza la recarga. False si ya está recargando o si los cargadores están llenos.
function PistolState.TryReload(self: PistolState, now: number): boolean
	if self._reloadStart ~= nil or self._magazines:IsFull() then
		return false
	end
	startReload(self, now)
	return true
end

-- Dispara una bala del cañón que toca: (true, cañón). False si está recargando o no pasó la cadencia (con
-- `tolerance` segundos de margen, para el jitter de la red). Con los cargadores vacíos empieza la recarga, como en
-- Unity, y devuelve false.
function PistolState.TryFire(self: PistolState, now: number, tolerance: number?): (boolean, number?)
	if self._reloadStart ~= nil or now < self._nextFire - (tolerance or 0) then
		return false, nil
	end
	if self._magazines:IsEmpty() then
		startReload(self, now)
		return false, nil
	end
	local ok, barrel = self._magazines:TryFire()
	if not ok then
		return false, nil
	end
	self._nextFire = now + self._fireInterval
	return true, barrel
end

-- Cambia la cadencia y la recarga (una mejora comprada en plena partida) sin tocar las balas. El próximo disparo y una
-- recarga en curso pasan a usar los tiempos nuevos.
function PistolState.SetTimes(self: PistolState, fireInterval: number, reloadTime: number)
	self._nextFire += fireInterval - self._fireInterval
	self._fireInterval = fireInterval
	self._reloadTime = reloadTime
end

-- Avanza la recarga: llena los cargadores al llegar a su punto y la termina al 100%.
function PistolState.Update(self: PistolState, now: number)
	local start = self._reloadStart
	if start == nil then
		return
	end
	if not self._filled and now >= start + self._reloadTime * self._fillPoint then
		self._magazines:Refill()
		self._filled = true
	end
	if now >= start + self._reloadTime then
		self._reloadStart = nil
	end
end

return PistolState
