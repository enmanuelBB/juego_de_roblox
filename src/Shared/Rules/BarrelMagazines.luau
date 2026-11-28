--!strict
-- Cargadores de un arma con varios cañones (por ejemplo dos pistolas). Cada cañón tiene su propio cargador y los
-- disparos se turnan: izquierda, derecha, izquierda... Si un cañón se queda sin balas, el otro sigue disparando solo.
-- Traducido de Assets/Scripts/Core/Data/BarrelMagazines.cs (Unity).
-- En Luau los cañones se numeran desde 1 (en C#, desde 0).

local BarrelMagazines = {}
BarrelMagazines.__index = BarrelMagazines

export type BarrelMagazines = typeof(setmetatable(
	{} :: {
		_ammo: { number },
		_magazineSize: number,
		_next: number,
	},
	BarrelMagazines
))

function BarrelMagazines.new(barrels: number, magazineSize: number): BarrelMagazines
	local ammo = table.create(math.max(1, barrels), 0)
	local self = setmetatable({ _ammo = ammo, _magazineSize = magazineSize, _next = 1 }, BarrelMagazines)
	self:Refill()
	return self
end

function BarrelMagazines.Barrels(self: BarrelMagazines): number
	return #self._ammo
end

function BarrelMagazines.MagazineSize(self: BarrelMagazines): number
	return self._magazineSize
end

-- Cañón al que le toca disparar (si no tiene balas, dispara el siguiente que tenga).
function BarrelMagazines.NextBarrel(self: BarrelMagazines): number
	return self._next
end

function BarrelMagazines.AmmoOf(self: BarrelMagazines, barrel: number): number
	return self._ammo[barrel]
end

function BarrelMagazines.Total(self: BarrelMagazines): number
	local sum = 0
	for _, ammo in self._ammo do
		sum += ammo
	end
	return sum
end

function BarrelMagazines.IsEmpty(self: BarrelMagazines): boolean
	return self:Total() == 0
end

function BarrelMagazines.IsFull(self: BarrelMagazines): boolean
	for _, ammo in self._ammo do
		if ammo < self._magazineSize then
			return false
		end
	end
	return true
end

-- Gasta una bala del cañón que toca (o del siguiente que tenga) y deja el turno al otro.
-- Devuelve (true, cañón) o (false, nil) si no queda ninguna.
function BarrelMagazines.TryFire(self: BarrelMagazines): (boolean, number?)
	local count = #self._ammo
	for step = 0, count - 1 do
		local candidate = (self._next - 1 + step) % count + 1
		if self._ammo[candidate] > 0 then
			self._ammo[candidate] -= 1
			self._next = candidate % count + 1
			return true, candidate
		end
	end

	return false, nil
end

-- Llena todos los cargadores y empieza otra vez por el primer cañón.
function BarrelMagazines.Refill(self: BarrelMagazines)
	for i = 1, #self._ammo do
		self._ammo[i] = self._magazineSize
	end
	self._next = 1
end

-- Copia de las balas de cada cañón, para mostrarlas en el HUD.
function BarrelMagazines.Snapshot(self: BarrelMagazines): { number }
	return table.clone(self._ammo)
end

return BarrelMagazines
