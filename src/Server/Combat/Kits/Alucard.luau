--!strict
-- Kit de Alucard en el servidor (fase 3, movido aquí en la fase 5 sin cambiar sus reglas): las dos pistolas, el
-- sangrado y la Q/E/F. Sigue a Shooting.cs y PlayerAbilities.cs de Unity sin los bonos del árbol (fase 6).
-- Atributos: Municion1, Municion2, Recargando, Niebla, Definitiva (más los comunes que publica PlayerCombat).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared.Data.GameData)
local AbilityDefinition = require(Shared.Data.AbilityDefinition)
local WeaponDefinition = require(Shared.Data.WeaponDefinition)
local AbilityCharges = require(Shared.Rules.AbilityCharges)
local TimedEffect = require(Shared.Rules.TimedEffect)
local BleedStacks = require(Shared.Rules.BleedStacks)
local PistolState = require(Shared.Rules.PistolState)
local AlucardKit = require(Shared.Rules.AlucardKit)
local RateLimiter = require(Shared.Rules.RateLimiter)
local Units = require(Shared.Util.Units)

local Combat = script.Parent.Parent
local Server = Combat.Parent
local EnemyService = require(Server.Enemies.EnemyService)
local PlayerLife = require(Combat.PlayerLife)
local Aim = require(Combat.Aim)
local Common = require(script.Parent.Common)

local Alucard = {}
Alucard.__index = Alucard

export type Alucard = typeof(setmetatable(
	{} :: {
		_player: Player,
		_pistol: PistolState.PistolState,
		_damage: number,
		_perStack: number,
		_bleedCap: number,
		_abilities: { any },
		_ranks: { number },
		_charges: { AbilityCharges.AbilityCharges },
		_mist: TimedEffect.TimedEffect,
		_ult: TimedEffect.TimedEffect,
		_ultRank: number,
		_riverNext: number,
		_levels: Common.Levels,
	},
	Alucard
))

local function weapon()
	return GameData.Weapon("Pistola")
end

function Alucard.new(player: Player, ranks: { number }, bleedLevel: number): Alucard
	local w = weapon()
	local abilities = Common.Abilities("alucard")
	local damage = Common.TestDamage(WeaponDefinition.DamageAt(w, 0))
	local t = Common.Now()
	return setmetatable({
		_player = player,
		_pistol = PistolState.new(
			WeaponDefinition.FireRateAt(w, 0),
			WeaponDefinition.ReloadTimeAt(w, 0),
			w.ammoFillPoint,
			w.barrels,
			w.magazineSize
		),
		_damage = damage,
		_perStack = BleedStacks.DamagePerStack(damage),
		_bleedCap = BleedStacks.CapForLevel(bleedLevel),
		_abilities = abilities,
		_ranks = ranks,
		_charges = Common.Charges(abilities, ranks, t),
		_mist = TimedEffect.new(),
		_ult = TimedEffect.new(),
		_ultRank = 0,
		_riverNext = math.huge,
		_levels = Common.NewLevels(),
	}, Alucard)
end

-- Rangos nuevos de la partida (subir Q/E/F o el sangrado, fase 6). La definitiva toma el rango nuevo al lanzarla.
function Alucard.SetRanks(self: Alucard, ranks: { number }, bleedLevel: number)
	self._ranks = table.clone(ranks)
	self._bleedCap = BleedStacks.CapForLevel(bleedLevel)
	Common.ApplyRanks(self._charges, self._abilities, self._ranks)
end

function Alucard.Weapon(_self: Alucard): any
	return weapon()
end

function Alucard.UpgradeLevel(self: Alucard, kind: string): number
	return (self._levels :: any)[kind] or 0
end

-- Una mejora de la estación: rehace la cadencia y la recarga (sin tocar las balas), el daño de la bala (y con él el
-- del Disparo pesado y el de cada pila de sangrado). Las pilas por impacto se leen en cada bala.
function Alucard.Upgrade(self: Alucard, kind: string): boolean
	local w = weapon()
	if not Common.LevelUp(self._levels, w, kind) then
		return false
	end
	local levels = self._levels
	self._pistol:SetTimes(
		WeaponDefinition.FireRateAt(w, levels.FireRate),
		WeaponDefinition.ReloadTimeAt(w, levels.Reload)
	)
	self._damage = Common.TestDamage(WeaponDefinition.DamageAt(w, levels.Damage))
	self._perStack = BleedStacks.DamagePerStack(self._damage)
	return true
end

function Alucard.CanAct(self: Alucard, t: number): boolean
	return not self._mist:IsActive(t)
end

function Alucard.Charges(self: Alucard): { AbilityCharges.AbilityCharges }
	return self._charges
end

function Alucard.Ranks(self: Alucard): { number }
	return self._ranks
end

local function ultimateIfActive(self: Alucard, t: number): any?
	return if self._ult:IsActive(t) then self._abilities[3] else nil
end

-- Bala básica que pegó: daño, sangrado y, con la definitiva, explosión y robo de vida (AfterBulletHit de Unity).
local function bulletHit(self: Alucard, enemy: EnemyService.Enemy, t: number)
	local ult = ultimateIfActive(self, t)
	local hit = AlucardKit.BulletHit(weapon(), self._levels.Bleed, ult, self._damage)
	local center = enemy.Position
	local id = enemy.Id
	EnemyService.Damage(id, self._damage)
	EnemyService.ApplyBleed(id, hit.Stacks, self._bleedCap, self._perStack)
	if ult then
		local neighbours = EnemyService.InRadius(center, Units.ToStuds(hit.SplashRadius), id)
		for _, other in neighbours do
			EnemyService.Damage(other, hit.Splash)
			EnemyService.ApplyBleed(other, hit.SplashStacks, self._bleedCap, self._perStack)
		end
		-- Como en Unity, del daño nominal (no del que alcanzó a quitar) aunque el enemigo muera o sea invulnerable.
		local direct = AlucardKit.DirectDamage(self._damage, hit.Splash, #neighbours)
		PlayerLife.Heal(self._player, AlucardKit.LifeSteal(ult, self._ultRank, direct))
	end
end

function Alucard.Fire(self: Alucard, t: number, origin: Vector3, direction: Vector3, enemyId: number?)
	self._pistol:Update(t)
	if self._pistol:TryFire(t, Common.FireTolerance) then
		local enemy = Aim.ValidTarget(self._player, origin, direction, enemyId, weapon().range)
		if enemy then
			bulletHit(self, enemy, t)
		end
	end
end

function Alucard.Reload(self: Alucard, t: number)
	self._pistol:Update(t)
	self._pistol:TryReload(t)
end

function Alucard.Charge(
	_self: Alucard,
	_t: number,
	_phase: string,
	_origin: Vector3?,
	_direction: Vector3?,
	_point: Vector3?
)
end

local function bleedAround(self: Alucard, center: Vector3, radiusMeters: number, stacks: number)
	for _, id in EnemyService.InRadius(center, Units.ToStuds(radiusMeters)) do
		EnemyService.ApplyBleed(id, stacks, self._bleedCap, self._perStack)
	end
end

function Alucard.Cast(
	self: Alucard,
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
	if ability.kind == "HeavyShot" then
		if origin == nil or direction == nil or not RateLimiter.IsEnemyId(target) then
			return
		end
		self._charges[slot]:TryUse(t)
		local enemy = Aim.ValidTarget(self._player, origin, direction, target, ability.range)
		if enemy then
			local damage = AlucardKit.HeavyShotDamage(ability, self._damage, rank)
			EnemyService.Damage(enemy.Id, damage)
			EnemyService.ApplyBleed(enemy.Id, ability.bleedStacks, self._bleedCap, self._perStack)
			local ult = ultimateIfActive(self, t)
			if ult then
				PlayerLife.Heal(self._player, AlucardKit.LifeSteal(ult, self._ultRank, damage)) -- nominal, como en Unity
			end
		end
	elseif ability.kind == "Mist" then
		self._charges[slot]:TryUse(t)
		self._mist:Start(t, AbilityDefinition.DurationAt(ability, rank))
		PlayerLife.SetInvulnerable(self._player, "niebla", true)
		PlayerLife.SetSpeedMultiplier(self._player, AbilityDefinition.SpeedMultiplierAt(ability, rank))
		local root = Aim.Root(self._player)
		if root then
			bleedAround(self, root.Position, ability.radius, ability.bleedStacks)
		end
	elseif ability.kind == "Ultimate" then
		self._charges[slot]:TryUse(t)
		self._ult:Start(t, AbilityDefinition.DurationAt(ability, rank))
		self._ultRank = rank
		self._riverNext = t + ability.riverTickSeconds
	end
end

local function endMist(self: Alucard)
	self._mist:Cancel()
	PlayerLife.SetInvulnerable(self._player, "niebla", false)
	PlayerLife.SetSpeedMultiplier(self._player, 1)
end

function Alucard.Step(self: Alucard, t: number, _dt: number)
	self._pistol:Update(t)
	if self._mist:TryFinish(t) then
		endMist(self)
	end
	local ult = self._abilities[3]
	if self._ult:IsActive(t) and ult then
		if t >= self._riverNext then
			self._riverNext = t + ult.riverTickSeconds
			local root = Aim.Root(self._player)
			if root and not PlayerLife.IsDown(self._player) then -- caído no ataca
				bleedAround(self, root.Position, ult.radius, ult.bleedStacks)
			end
		end
	else
		self._ult:TryFinish(t)
	end
end

function Alucard.Publish(self: Alucard, t: number, set: Common.Setter)
	local magazines = self._pistol:Magazines()
	set("Municion1", magazines:AmmoOf(1))
	set("Municion2", magazines:AmmoOf(2))
	set("Recargando", self._pistol:IsReloading())
	set("Niebla", self._mist:IsActive(t))
	set("Definitiva", self._ult:IsActive(t))
end

-- Caer no corta la niebla ni la definitiva (como en la fase 3: siguen su curso); reiniciar o cambiar sí.
function Alucard.Stop(self: Alucard, reason: Common.StopReason)
	if reason ~= "downed" and self._mist:IsActive(Common.Now()) then
		endMist(self)
	end
end

return Alucard
