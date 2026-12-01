--!strict
-- Kit de Guts en el servidor (fase 5, kit base sin el árbol): espada en cono con Furia y aturdimiento, Q Llamarada con
-- quemadura, E Embestida invulnerable con un disparo al levantarse y F Armadura (interruptor que drena vida).
-- Sigue a Shooting.cs (UpdateSword, SwingSword), FlameBurst.cs, GutsDash.cs y BerserkArmor.cs de Unity. Las cuentas
-- están en Shared/Rules/GutsKit. El servidor calcula las áreas desde la dirección de la mira que manda el cliente.
-- Atributos: Furia, FuriaMax, Armadura, Embistiendo, DisparoEmbestida (punto en studs del último disparo de la salva).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared.Data.GameData)
local AbilityDefinition = require(Shared.Data.AbilityDefinition)
local SwordDefinition = require(Shared.Data.SwordDefinition)
local AbilityCharges = require(Shared.Rules.AbilityCharges)
local FuryMeter = require(Shared.Rules.FuryMeter)
local BerserkDrain = require(Shared.Rules.BerserkDrain)
local StunRules = require(Shared.Rules.StunRules)
local TargetPicker = require(Shared.Rules.TargetPicker)
local GutsKit = require(Shared.Rules.GutsKit)
local Units = require(Shared.Util.Units)

local Combat = script.Parent.Parent
local Server = Combat.Parent
local EnemyService = require(Server.Enemies.EnemyService)
local PlayerLife = require(Combat.PlayerLife)
local Aim = require(Combat.Aim)
local Common = require(script.Parent.Common)

local Guts = {}
Guts.__index = Guts

local INVULNERABLE_SOURCE = "embestida"

type Swing = { At: number, Forward: Vector3 }
type Dash = { Rank: number, ShotAt: number?, Until: number }

export type Guts = typeof(setmetatable(
	{} :: {
		_player: Player,
		_sword: any,
		_abilities: { any },
		_ranks: { number },
		_charges: { AbilityCharges.AbilityCharges },
		_fury: FuryMeter.FuryMeter,
		_nextSwing: number,
		_swing: Swing?,
		_dash: Dash?,
		_armorOn: boolean,
		_armorRank: number,
		_drain: BerserkDrain.BerserkDrain,
		_rng: Random,
		_lastShot: Vector3?,
		_levels: Common.Levels,
	},
	Guts
))

function Guts.new(player: Player, ranks: { number }, _bleedLevel: number): Guts
	local sword = GameData.Weapon("Espada")
	local abilities = Common.Abilities("guts")
	return setmetatable({
		_player = player,
		_sword = sword,
		_abilities = abilities,
		_ranks = ranks,
		_charges = Common.Charges(abilities, ranks, Common.Now()),
		_fury = FuryMeter.new(sword.furyMax),
		_nextSwing = 0,
		_swing = nil,
		_dash = nil,
		_armorOn = false,
		_armorRank = 0,
		_drain = BerserkDrain.new(),
		_rng = Random.new(),
		_lastShot = nil,
		_levels = Common.NewLevels(),
	}, Guts)
end

-- Rangos nuevos de la partida (fase 6). La armadura puesta conserva el rango con que se la puso.
function Guts.SetRanks(self: Guts, ranks: { number }, _bleedLevel: number)
	self._ranks = table.clone(ranks)
	Common.ApplyRanks(self._charges, self._abilities, self._ranks)
end

function Guts.Weapon(self: Guts): any
	return self._sword
end

function Guts.UpgradeLevel(self: Guts, kind: string): number
	return (self._levels :: any)[kind] or 0
end

-- Una mejora de la estación. Cadencia, Aturdir y Daño se leen en cada golpe, así que basta con subir el nivel.
function Guts.Upgrade(self: Guts, kind: string): boolean
	return Common.LevelUp(self._levels, self._sword, kind)
end

function Guts.Charges(self: Guts): { AbilityCharges.AbilityCharges }
	return self._charges
end

function Guts.Ranks(self: Guts): { number }
	return self._ranks
end

function Guts.CanAct(_self: Guts, _t: number): boolean
	return true
end

function Guts.Reload(_self: Guts, _t: number) end

function Guts.Charge(
	_self: Guts,
	_t: number,
	_phase: string,
	_origin: Vector3?,
	_direction: Vector3?,
	_point: Vector3?
)
end

local function armor(self: Guts): any
	return self._abilities[3]
end

-- Daño de la espada (la base de la llamarada y de la salva), con la armadura si está puesta.
local function swordDamage(self: Guts): number
	local multiplier = if self._armorOn
		then AbilityDefinition.BerserkDamageAt(armor(self), self._armorRank)
		else 1
	return Common.TestDamage(GutsKit.SwordDamage(self._sword, self._levels.Damage, multiplier))
end

-- ---------------------------------------------------------------- espada

function Guts.Fire(self: Guts, t: number, _origin: Vector3, direction: Vector3, _enemyId: number?)
	if t + Common.FireTolerance < self._nextSwing then
		return
	end
	local cadence = if self._armorOn then armor(self).cadenceMultiplier else 1
	self._nextSwing = t + GutsKit.SwingInterval(self._sword, self._levels.FireRate, cadence)
	-- El daño cae un instante después del clic (hitDelay), desde donde esté Guts en ese momento.
	self._swing = { At = t + self._sword.hitDelay, Forward = Aim.Flat(self._player, direction) }
end

-- Todos los enemigos vivos dentro del cono reciben el golpe; cada uno tira su propio dado de aturdimiento.
local function swing(self: Guts, forward: Vector3)
	local root = Aim.Root(self._player)
	if root == nil then
		return
	end
	local sword = self._sword
	local arc = GutsKit.SwingArc(sword, if self._armorOn then armor(self).swingArcDegrees else nil)
	local targets = EnemyService.InCone(root.Position, forward, Units.ToStuds(sword.range), arc)
	-- Un golpe que no toca a nadie ni carga ni gasta la Furia.
	if #targets == 0 then
		return
	end
	-- Furia llena: este golpe sale potenciado (daño x2 y aturdimiento seguro) y gasta la barra.
	local empowered = self._fury:TryConsume()
	local damage = swordDamage(self)
	if empowered then
		damage = GutsKit.Empower(damage, sword)
	end
	local stunChance = SwordDefinition.StunChanceAt(sword, self._levels.Reload)
	for _, id in targets do
		EnemyService.Damage(id, damage) -- primero el daño: si muere, Stun lo ignora
		if empowered or StunRules.Roll(stunChance, self._rng:NextNumber()) then
			EnemyService.Stun(id, sword.stunSeconds)
		end
	end
	if not empowered then
		local gain = if self._armorOn then armor(self).furyGainMultiplier else 1
		self._fury:Add(GutsKit.FuryGain(sword, #targets, gain))
	end
end

-- ---------------------------------------------------------------- habilidades

-- Q: cono de fuego que daña y quema. Entra en enfriamiento aunque no toque a nadie; solo entonces gasta la Furia.
local function flame(self: Guts, t: number, ability: any, rank: number, direction: Vector3?)
	self._charges[1]:TryUse(t)
	local root = Aim.Root(self._player)
	if root == nil then
		return
	end
	local forward = Aim.Flat(self._player, direction or Vector3.zero)
	local targets =
		EnemyService.InCone(root.Position, forward, Units.ToStuds(ability.range), ability.coneDegrees)
	if #targets == 0 then
		return
	end
	local burst = GutsKit.Flame(ability, rank, swordDamage(self), self._fury:TryConsume(), self._sword)
	for _, id in targets do
		EnemyService.Damage(id, burst.Damage)
		EnemyService.Burn(id, burst.Seconds, burst.Tick, burst.TickSeconds)
	end
end

-- E: el cliente mueve a Guts; aquí, la invulnerabilidad y el disparo al levantarse.
local function dash(self: Guts, t: number, ability: any, rank: number)
	self._charges[2]:TryUse(t)
	PlayerLife.SetInvulnerable(self._player, INVULNERABLE_SOURCE, true)
	self._dash = {
		Rank = rank,
		ShotAt = t + ability.dashSeconds + ability.riseSeconds,
		Until = t + GutsKit.InvulnerableSeconds(ability, 1),
	}
end

-- La salva (1 disparo en el kit base) al enemigo vivo más cercano al alcance. Sin nadie, no gasta Furia.
local function volley(self: Guts, ability: any, rank: number)
	local root = Aim.Root(self._player)
	if root == nil then
		return
	end
	local origin = root.Position
	local range = Units.ToStuds(ability.shotRange)
	local ids = EnemyService.InRadius(origin, range)
	local positions = {}
	for i, id in ids do
		local enemy = EnemyService.Get(id)
		positions[i] = if enemy then enemy.Position else origin + Vector3.new(0, 0, 1e6)
	end
	local plan = TargetPicker.PlanShots(origin, positions, range, 1)
	if #plan == 0 then
		return
	end
	local damage =
		GutsKit.DashShotDamage(ability, rank, swordDamage(self), self._fury:TryConsume(), self._sword)
	for _, index in plan do
		local target = EnemyService.Get(ids[index])
		if target == nil then -- un disparo anterior ya lo mató: el vivo más cercano
			local nearest = TargetPicker.NearestIndex(origin, positions, range)
			target = if nearest then EnemyService.Get(ids[nearest]) else nil
		end
		if target then
			self._lastShot = target.Position
			EnemyService.Damage(target.Id, damage)
		end
	end
end

local function armorOn(self: Guts, ability: any, rank: number)
	self._armorOn = true
	self._armorRank = rank
	self._drain:Reset()
	PlayerLife.SetDamageTakenMultiplier(self._player, math.max(0.1, ability.damageTakenMultiplier))
	-- Rugido: aturde a los enemigos cercanos (los jefes son inmunes).
	local root = Aim.Root(self._player)
	if root then
		for _, id in EnemyService.InRadius(root.Position, Units.ToStuds(ability.roarRadius)) do
			EnemyService.Stun(id, ability.roarStunSeconds)
		end
	end
end

-- La apaga; con `cooldown` empieza el enfriamiento (a mano, sola al llegar a 1 o al caer).
local function armorOff(self: Guts, t: number, cooldown: boolean)
	if not self._armorOn then
		return
	end
	self._armorOn = false
	PlayerLife.SetDamageTakenMultiplier(self._player, 1)
	if cooldown then
		self._charges[3]:TryUse(t)
	end
end

function Guts.Cast(self: Guts, t: number, slot: number, _origin: Vector3?, direction: Vector3?, _target: any)
	local ability = self._abilities[slot]
	local rank = self._ranks[slot]
	if ability == nil or rank < 1 then
		return
	end
	-- La armadura es un interruptor: puesta, la tecla la apaga siempre (aunque haya enfriamiento).
	if ability.kind == "Berserk" and self._armorOn then
		armorOff(self, t, true)
		return
	end
	if self._charges[slot]:Available(t) <= 0 then
		return
	end
	if ability.kind == "FlameBurst" then
		flame(self, t, ability, rank, direction)
	elseif ability.kind == "Dash" then
		if self._dash == nil then
			dash(self, t, ability, rank)
		end
	elseif ability.kind == "Berserk" then
		armorOn(self, ability, rank) -- el enfriamiento empieza al apagarla
	end
end

-- ---------------------------------------------------------------- reloj

function Guts.Step(self: Guts, t: number, dt: number)
	local pending = self._swing
	if pending and t >= pending.At then
		self._swing = nil
		if not PlayerLife.IsDown(self._player) then -- caído, el golpe se pierde
			swing(self, pending.Forward)
		end
	end

	local current = self._dash
	if current then
		if current.ShotAt and t >= current.ShotAt then
			current.ShotAt = nil
			volley(self, self._abilities[2], current.Rank)
		end
		if t >= current.Until then
			PlayerLife.SetInvulnerable(self._player, INVULNERABLE_SOURCE, false)
			self._dash = nil
		end
	end

	if self._armorOn then
		local health = (self._player:GetAttribute("Vida") :: number?) or 0
		local max = (self._player:GetAttribute("VidaMax") :: number?) or 0
		local lose = BerserkDrain.Allowed(
			health,
			self._drain:Advance(dt, max, AbilityDefinition.BerserkDrainAt(armor(self), self._armorRank))
		)
		if lose > 0 then
			PlayerLife.Drain(self._player, lose)
		end
		if BerserkDrain.ShouldStop(health - lose) then
			armorOff(self, t, true)
		end
	end
end

function Guts.Publish(self: Guts, _t: number, set: Common.Setter)
	set("Furia", self._fury:Current())
	set("FuriaMax", self._fury:Max())
	set("Armadura", self._armorOn)
	set("Embistiendo", self._dash ~= nil and self._dash.ShotAt ~= nil)
	set("DisparoEmbestida", self._lastShot)
end

-- Corta lo que esté en curso. Al caer con la armadura puesta empieza su enfriamiento (decisión del diseño de la fase
-- 5: caer no sirve para reiniciarla); al reiniciar o cambiar de personaje, no.
function Guts.Stop(self: Guts, reason: Common.StopReason)
	self._swing = nil
	if self._dash then
		PlayerLife.SetInvulnerable(self._player, INVULNERABLE_SOURCE, false)
		self._dash = nil
	end
	armorOff(self, Common.Now(), reason == "downed")
end

return Guts
