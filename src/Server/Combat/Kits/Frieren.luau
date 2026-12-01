--!strict
-- Kit de Frieren en el servidor (fase 5, kit base sin el árbol): maná, disparo básico (clic derecho), Zoltraak con
-- carga (clic izquierdo; la carga la mide el servidor entre "begin" y "release"), Q Rayo de maná que atraviesa,
-- E Campo de flores que cura a todos los jugadores dentro (D68) y frena a los enemigos, y F Pulso de maná que aturde,
-- frena y vuelve instantáneo el Zoltraak. Sigue a Shooting.cs (UpdateStaff, maná), ZoltraakCaster.cs, ManaBeam.cs,
-- PiercingBeam.cs, FlowerField.cs, ManaPulseEffect.cs y PlayerAbilities.cs (TryCast con castSeconds) de Unity.
-- Atributos: Mana (entero), ManaMax, CargandoDesde (hora del servidor o 0), Pulso, Campo.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared.Data.GameData)
local AbilityDefinition = require(Shared.Data.AbilityDefinition)
local WeaponDefinition = require(Shared.Data.WeaponDefinition)
local StaffDefinition = require(Shared.Data.StaffDefinition)
local AbilityCharges = require(Shared.Rules.AbilityCharges)
local ManaPool = require(Shared.Rules.ManaPool)
local FlowerFieldRules = require(Shared.Rules.FlowerFieldRules)
local BeamAim = require(Shared.Rules.BeamAim)
local FrierenKit = require(Shared.Rules.FrierenKit)
local Units = require(Shared.Util.Units)

local Combat = script.Parent.Parent
local Server = Combat.Parent
local EnemyService = require(Server.Enemies.EnemyService)
local PlayerLife = require(Combat.PlayerLife)
local Aim = require(Combat.Aim)
local Common = require(script.Parent.Common)

local Frieren = {}
Frieren.__index = Frieren

type Pending = { Slot: number, Rank: number, At: number, Origin: Vector3?, Direction: Vector3? }
type Field = {
	Center: Vector3,
	Radius: number, -- studs
	EndsAt: number,
	NextTick: number,
	Rank: number,
	Heals: { [Player]: FlowerFieldRules.HealOverTime },
	Disc: Part,
}
type Pulse = { EndsAt: number, NextTick: number }

export type Frieren = typeof(setmetatable(
	{} :: {
		_player: Player,
		_staff: any,
		_abilities: { any },
		_ranks: { number },
		_charges: { AbilityCharges.AbilityCharges },
		_mana: ManaPool.ManaPool,
		_nextFire: number,
		_nextZoltraak: number,
		_chargeStart: number?,
		_pending: Pending?,
		_field: Field?,
		_pulse: Pulse?,
		_levels: Common.Levels,
		_beamSlot: number?,
	},
	Frieren
))

local function slotOf(abilities: { any }, kind: string): number?
	for slot, ability in abilities do
		if ability.kind == kind then
			return slot
		end
	end
	return nil
end

function Frieren.new(player: Player, ranks: { number }, _bleedLevel: number): Frieren
	local staff = GameData.Weapon("Baston")
	local abilities = Common.Abilities("maga")
	-- El rayo de maná usa el enfriamiento del bastón, no el de su rango (CooldownFor de Unity).
	local override = {}
	local beamSlot = slotOf(abilities, "ManaBeam")
	if beamSlot then
		override[beamSlot] = StaffDefinition.AbilityCooldownAt(staff, 0)
	end
	return setmetatable({
		_player = player,
		_staff = staff,
		_abilities = abilities,
		_ranks = ranks,
		_charges = Common.Charges(abilities, ranks, Common.Now(), override),
		_mana = ManaPool.new(staff.manaMax, StaffDefinition.ManaRegenAt(staff, 0)),
		_nextFire = 0,
		_nextZoltraak = 0,
		_chargeStart = nil,
		_pending = nil,
		_field = nil,
		_pulse = nil,
		_levels = Common.NewLevels(),
		_beamSlot = beamSlot,
	}, Frieren)
end

-- Rangos nuevos de la partida (fase 6). El rayo conserva el enfriamiento del bastón (con su nivel de Maná).
function Frieren.SetRanks(self: Frieren, ranks: { number }, _bleedLevel: number)
	self._ranks = table.clone(ranks)
	local override = {}
	if self._beamSlot then
		override[self._beamSlot] = StaffDefinition.AbilityCooldownAt(self._staff, self._levels.Reload)
	end
	Common.ApplyRanks(self._charges, self._abilities, self._ranks, override)
end

function Frieren.Weapon(self: Frieren): any
	return self._staff
end

function Frieren.UpgradeLevel(self: Frieren, kind: string): number
	return (self._levels :: any)[kind] or 0
end

-- Una mejora de la estación. "Maná" cambia la regeneración (sin rellenar la reserva) y el enfriamiento del rayo (sin
-- llenar la carga, como BuyUpgrade de Unity); Cadencia y Poder se leen en cada disparo.
function Frieren.Upgrade(self: Frieren, kind: string): boolean
	local staff = self._staff
	if not Common.LevelUp(self._levels, staff, kind) then
		return false
	end
	local reload = self._levels.Reload
	self._mana:Configure(staff.manaMax, StaffDefinition.ManaRegenAt(staff, reload))
	if self._beamSlot then
		self._charges[self._beamSlot]:SetRecharge(StaffDefinition.AbilityCooldownAt(staff, reload))
	end
	return true
end

function Frieren.Charges(self: Frieren): { AbilityCharges.AbilityCharges }
	return self._charges
end

function Frieren.Ranks(self: Frieren): { number }
	return self._ranks
end

function Frieren.CanAct(_self: Frieren, _t: number): boolean
	return true
end

function Frieren.Reload(_self: Frieren, _t: number) end

-- ---------------------------------------------------------------- disparo básico y Zoltraak

function Frieren.Fire(self: Frieren, t: number, origin: Vector3, direction: Vector3, enemyId: number?)
	-- Cargando el Zoltraak no sale el disparo básico (UpdateStaff de Unity).
	if self._chargeStart ~= nil or t + Common.FireTolerance < self._nextFire then
		return
	end
	self._nextFire = t + WeaponDefinition.FireRateAt(self._staff, self._levels.FireRate)
	local enemy = Aim.ValidTarget(self._player, origin, direction, enemyId, self._staff.range)
	if enemy then
		EnemyService.Damage(
			enemy.Id,
			Common.TestDamage(WeaponDefinition.DamageAt(self._staff, self._levels.Damage))
		)
	end
end

local function explode(self: Frieren, point: Vector3, fraction: number)
	local blast = FrierenKit.Zoltraak(self._staff, fraction, self._levels.Damage)
	local damage = Common.TestDamage(blast.Damage)
	for _, id in EnemyService.InRadius(point, Units.ToStuds(blast.Radius)) do
		EnemyService.Damage(id, damage)
	end
end

local function release(self: Frieren, t: number, point: Vector3?)
	local staff = self._staff
	local instant = self._pulse ~= nil
	local fraction = 1
	if instant then
		-- Con el pulso: sin carga y sin maná, uno por clic.
		self._chargeStart = nil
		if t + Common.FireTolerance < self._nextZoltraak then
			return
		end
	else
		local start = self._chargeStart
		self._chargeStart = nil
		if start == nil then
			return
		end
		fraction = FrierenKit.ChargeFraction(staff.zoltraakChargeSeconds, t - start)
	end
	if point == nil then
		return
	end
	local target = Aim.ValidPoint(self._player, point, staff.zoltraakRange)
	if target == nil then
		return
	end
	-- El maná se cobra al soltar: si ya no alcanza, no sale.
	if not instant and not self._mana:TrySpend(staff.zoltraakManaCost) then
		return
	end
	self._nextZoltraak = t + (if instant then staff.zoltraakInstantPause else staff.zoltraakPause)
	explode(self, target, fraction)
end

function Frieren.Charge(
	self: Frieren,
	t: number,
	phase: string,
	_origin: Vector3?,
	_direction: Vector3?,
	point: Vector3?
)
	if phase == "begin" then
		if
			self._pulse == nil
			and self._chargeStart == nil
			and t + Common.FireTolerance >= self._nextZoltraak
			and self._mana:Current() >= self._staff.zoltraakManaCost
		then
			self._chargeStart = t
		end
	elseif phase == "release" then
		release(self, t, point)
	else
		self._chargeStart = nil
	end
end

-- ---------------------------------------------------------------- habilidades

local function beam(self: Frieren, t: number, slot: number, origin: Vector3?, direction: Vector3?)
	local staff = self._staff
	local head = Aim.Head(self._player)
	if head == nil or origin == nil or direction == nil then
		return
	end
	if not self._mana:TrySpend(staff.abilityManaCost) then
		return -- sin maná no sale ni gasta la carga
	end
	self._charges[slot]:TryUse(t)
	-- Del bastón (la cabeza) hacia el punto exacto de la mira, con su altura (BeamAim).
	local from = head.Position
	local dir = BeamAim.Direction(from, origin + direction, direction)
	local length = Units.ToStuds(staff.abilityRange)
	local wall = Aim.FirstWall(from, from + dir * length)
	if wall then
		length = (wall - from).Magnitude
	end
	local damage = Common.TestDamage(StaffDefinition.AbilityDamageAt(staff, self._levels.Damage))
	for _, id in EnemyService.AlongBeam(from, dir, length, Units.ToStuds(staff.abilityBeamRadius)) do
		EnemyService.Damage(id, damage)
	end
end

local function removeField(self: Frieren)
	local field = self._field
	if field then
		field.Disc:Destroy()
		self._field = nil
	end
end

local function effectsFolder(): Instance
	local existing = workspace:FindFirstChild("Efectos")
	if existing then
		return existing
	end
	local created = Instance.new("Folder")
	created.Name = "Efectos"
	created.Parent = workspace
	return created
end

local function placeField(self: Frieren, t: number, slot: number, ability: any, rank: number, target: any)
	local root = Aim.Root(self._player)
	if root == nil or typeof(target) ~= "Vector3" then
		return
	end
	local clamped = FlowerFieldRules.ClampPoint(root.Position, target, Units.ToStuds(ability.fieldPlaceRange))
	local center = Aim.ValidPoint(self._player, clamped, ability.fieldPlaceRange)
	if center == nil then
		return
	end
	if not self._mana:TrySpend(ability.manaCost) then
		return
	end
	self._charges[slot]:TryUse(t)
	removeField(self) -- uno nuevo reemplaza al anterior
	local radius = Units.ToStuds(ability.radius)
	local disc = Instance.new("Part")
	disc.Name = "CampoDeFlores"
	disc.Shape = Enum.PartType.Cylinder
	disc.Size = Vector3.new(0.2, radius * 2, radius * 2)
	disc.CFrame = CFrame.new(center + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90))
	disc.Anchored = true
	disc.CanCollide = false
	disc.CanQuery = false
	disc.CanTouch = false
	disc.CastShadow = false
	disc.Material = Enum.Material.Neon
	disc.Color = Color3.fromRGB(255, 160, 210)
	disc.Transparency = 0.5
	disc.Parent = effectsFolder()
	self._field = {
		Center = center,
		Radius = radius,
		EndsAt = t + AbilityDefinition.DurationAt(ability, rank),
		NextTick = t,
		Rank = rank,
		Heals = {},
		Disc = disc,
	}
end

local function pulse(self: Frieren, t: number, slot: number, ability: any, rank: number)
	if not self._mana:TrySpend(ability.manaCost) then
		return
	end
	self._charges[slot]:TryUse(t)
	self._chargeStart = nil
	self._pulse = { EndsAt = t + AbilityDefinition.DurationAt(ability, rank), NextTick = t }
	-- Aturde una sola vez a todos los del radio (los jefes son inmunes).
	local root = Aim.Root(self._player)
	if root then
		for _, id in EnemyService.InRadius(root.Position, Units.ToStuds(ability.radius)) do
			EnemyService.Stun(id, ability.pulseStunSeconds)
		end
	end
end

local function execute(
	self: Frieren,
	t: number,
	slot: number,
	rank: number,
	origin: Vector3?,
	direction: Vector3?
)
	local ability = self._abilities[slot]
	if ability.kind == "ManaBeam" then
		beam(self, t, slot, origin, direction)
	elseif ability.kind == "ManaPulse" then
		pulse(self, t, slot, ability, rank)
	end
end

-- Maná que pide una habilidad antes de empezar el gesto (si al terminarlo ya no alcanza, no sale).
local function manaCostOf(self: Frieren, ability: any): number
	return if ability.kind == "ManaBeam" then self._staff.abilityManaCost else ability.manaCost
end

function Frieren.Cast(
	self: Frieren,
	t: number,
	slot: number,
	origin: Vector3?,
	direction: Vector3?,
	target: any
)
	local ability = self._abilities[slot]
	local rank = self._ranks[slot]
	if ability == nil or rank < 1 or self._charges[slot]:Available(t) <= 0 then
		return
	end
	if ability.kind == "FlowerField" then
		placeField(self, t, slot, ability, rank, target)
		return
	end
	if self._pending ~= nil or self._mana:Current() < manaCostOf(self, ability) then
		return -- ya está lanzando otra, o no alcanza el maná
	end
	if ability.castSeconds > 0 then
		self._pending =
			{ Slot = slot, Rank = rank, At = t + ability.castSeconds, Origin = origin, Direction = direction }
	else
		execute(self, t, slot, rank, origin, direction)
	end
end

-- ---------------------------------------------------------------- reloj

local function tickField(self: Frieren, t: number)
	local field = self._field
	if field == nil then
		return
	end
	if t >= field.EndsAt then
		removeField(self)
		return
	end
	if t < field.NextTick then
		return
	end
	local ability = self._abilities[slotOf(self._abilities, "FlowerField") or 2]
	local step = ability.fieldTickSeconds
	field.NextTick = t + step
	-- Cura a todos los jugadores de pie que estén dentro (D68; en Unity solo a Frieren).
	for _, other in Players:GetPlayers() do
		local root = Aim.Root(other)
		if
			root
			and not PlayerLife.IsDown(other)
			and FlowerFieldRules.Contains(field.Center, field.Radius, root.Position)
		then
			local heal = field.Heals[other] or FlowerFieldRules.HealOverTime.new()
			field.Heals[other] = heal
			local max = (other:GetAttribute("VidaMax") :: number?) or 0
			local amount = heal:Add(max, ability.fieldHealFractionPerSecond, step)
			if amount > 0 then
				PlayerLife.Heal(other, amount)
			end
		end
	end
	-- Ralentiza a los enemigos dentro; dura un poco más que el tick: al salir se recuperan casi enseguida.
	for _, id in EnemyService.InRadius(field.Center, field.Radius) do
		EnemyService.Slow(id, ability.fieldSlowFraction, step * 2)
	end
end

local function tickPulse(self: Frieren, t: number, dt: number)
	local current = self._pulse
	if current == nil then
		return
	end
	if t >= current.EndsAt then
		self._pulse = nil
		return
	end
	local slot = slotOf(self._abilities, "ManaPulse") or 3
	local ability = self._abilities[slot]
	-- Las otras habilidades se recargan más rápido (el pulso no se acelera a sí mismo).
	local extra = FrierenKit.PulseSpeedUp(dt, ability.pulseCooldownBoost)
	for other = 1, 3 do
		if other ~= slot then
			self._charges[other]:SpeedUp(extra)
		end
	end
	if t < current.NextTick then
		return
	end
	current.NextTick = t + FrierenKit.PulseTickSeconds
	local root = Aim.Root(self._player)
	if root then
		for _, id in EnemyService.InRadius(root.Position, Units.ToStuds(ability.radius)) do
			EnemyService.Slow(id, ability.pulseSlowFraction, FrierenKit.PulseTickSeconds * 2)
		end
	end
end

function Frieren.Step(self: Frieren, t: number, dt: number)
	self._mana:Tick(dt)
	local start = self._chargeStart
	if start and t - start > FrierenKit.MaxChargeHold then
		self._chargeStart = nil
	end
	local pending = self._pending
	if pending and t >= pending.At then
		self._pending = nil
		-- Si cayó entre medio, se pierde sin gastar nada (TickPendingCast de Unity).
		if not PlayerLife.IsDown(self._player) then
			execute(self, t, pending.Slot, pending.Rank, pending.Origin, pending.Direction)
		end
	end
	tickField(self, t)
	tickPulse(self, t, dt)
end

function Frieren.Publish(self: Frieren, _t: number, set: Common.Setter)
	set("Mana", math.floor(self._mana:Current()))
	set("ManaMax", self._mana:Max())
	set("CargandoDesde", self._chargeStart or 0)
	set("Pulso", self._pulse ~= nil)
	set("Campo", self._field ~= nil)
end

-- Al caer se cortan la carga y lo que se estaba lanzando; el campo y el pulso siguen su curso. Al reiniciar o cambiar
-- de personaje, también se quitan.
function Frieren.Stop(self: Frieren, reason: Common.StopReason)
	self._chargeStart = nil
	self._pending = nil
	if reason ~= "downed" then
		removeField(self)
		self._pulse = nil
	end
end

return Frieren
