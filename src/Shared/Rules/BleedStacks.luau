--!strict
-- Pilas de sangrado de UN enemigo. Las pilas son permanentes: duran hasta que el enemigo muere (o se reutiliza y se
-- llama a Clear). Cada `TickSeconds` el enemigo recibe pilas × daño por pila.
-- Traducido de Assets/Scripts/Core/Data/BleedStacks.cs (Unity).

local Mathf = require(script.Parent.Parent.Util.Mathf)

local BleedStacks = {}
BleedStacks.__index = BleedStacks

BleedStacks.TickSeconds = 1

-- Fracción del daño de una bala que hace cada pila por tick.
BleedStacks.DamageFraction = 0.10

-- Tope de pilas con el nivel de sangrado 1.
BleedStacks.BaseCap = 5

export type BleedStacks = typeof(setmetatable(
	{} :: {
		_stacks: number,
		_cap: number,
		_timer: number,
		_hemorrhaged: boolean,
	},
	BleedStacks
))

function BleedStacks.new(): BleedStacks
	return setmetatable(
		{ _stacks = 0, _cap = BleedStacks.BaseCap, _timer = 0, _hemorrhaged = false },
		BleedStacks
	)
end

function BleedStacks.Stacks(self: BleedStacks): number
	return self._stacks
end

function BleedStacks.Cap(self: BleedStacks): number
	return self._cap
end

function BleedStacks.IsBleeding(self: BleedStacks): boolean
	return self._stacks > 0
end

-- Suma pilas hasta el tope. Devuelve cuántas se sumaron de verdad.
function BleedStacks.Add(self: BleedStacks, amount: number, cap: number): number
	self._cap = math.max(1, cap)
	if amount <= 0 then
		return 0
	end

	local before = self._stacks
	self._stacks = math.min(self._stacks + amount, self._cap)

	-- El primer sangrado arranca su reloj de cero: el primer tick llega 1 s después.
	if before == 0 then
		self._timer = 0
	end
	return self._stacks - before
end

-- Avanza el reloj. Devuelve cuántos ticks cumplieron en este avance (normalmente 0 o 1;
-- más de uno solo si el avance es mayor que un segundo, p. ej. tras una pausa larga).
function BleedStacks.Advance(self: BleedStacks, deltaTime: number): number
	if self._stacks <= 0 or deltaTime <= 0 then
		return 0
	end

	self._timer += deltaTime
	local ticks = 0
	while self._timer >= BleedStacks.TickSeconds - Mathf.TimeEpsilon do
		self._timer -= BleedStacks.TickSeconds
		ticks += 1
	end
	return ticks
end

-- Daño de un tick con las pilas actuales.
function BleedStacks.TickDamage(self: BleedStacks, damagePerStack: number): number
	return self._stacks * math.max(0, damagePerStack)
end

-- Hemorragia: true una sola vez por enemigo, la primera vez que sus pilas llegan al tope.
function BleedStacks.TryHemorrhage(self: BleedStacks): boolean
	if self._hemorrhaged or self._stacks <= 0 or self._stacks < self._cap then
		return false
	end

	self._hemorrhaged = true
	return true
end

-- 0 sin sangrado y 1 con las pilas al tope: intensidad del tinte rojo.
function BleedStacks.Intensity(self: BleedStacks): number
	return if self._cap <= 0 then 0 else Mathf.Clamp01(self._stacks / self._cap)
end

function BleedStacks.Clear(self: BleedStacks)
	self._stacks = 0
	self._timer = 0
	self._cap = BleedStacks.BaseCap
	self._hemorrhaged = false
end

-- Daño de cada pila por tick: el 10% del daño de una bala más la fracción extra del árbol
-- (Sangre espesa: 0,02 = 10% → 12%), mínimo 1.
function BleedStacks.DamagePerStack(bulletDamage: number, extraFraction: number?): number
	local extra = math.max(0, extraFraction or 0)
	return math.max(1, Mathf.RoundToInt(bulletDamage * (BleedStacks.DamageFraction + extra)))
end

-- Tope de pilas por enemigo: 5 en el nivel 1 y +1 por cada nivel de sangrado.
function BleedStacks.CapForLevel(bleedLevel: number): number
	return BleedStacks.BaseCap - 1 + math.max(1, bleedLevel)
end

return BleedStacks
