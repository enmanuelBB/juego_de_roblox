--!strict
-- Cerebro de los jefes y minijefes (fase 4): ejecuta las habilidades de su definición (embestida, invocar, enfurecer,
-- resucitar y disparar) según su vida. Traducido de Assets/Scripts/Gameplay/Enemies/BossController.cs (Unity), con
-- las reglas ya traducidas (BossRules, AbilityTimers, BossPhaseState). Los jefes se mueven y mueren como cualquier
-- enemigo (EnemyService); aquí solo se decide cuándo usan cada habilidad.
-- Publica en workspace el jefe que apareció último: JefeNombre, JefeVida, JefeVidaMax y JefeEstado ("", "aviso",
-- "embiste"); sin jefe vivo quedan en nil.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BossRules = require(Shared.Rules.BossRules)
local Units = require(Shared.Util.Units)
local Mathf = require(Shared.Util.Mathf)
local EnemyService = require(script.Parent.EnemyService)
local ProjectileService = require(script.Parent.ProjectileService)
local PlayerLife = require(script.Parent.Parent.Combat.PlayerLife)

local BossBrain = {}

BossBrain.ProjectileSize = 0.55 -- metros (el tamaño por defecto de EnemyProjectile.Launch en Unity)

type Brain = {
	Id: number,
	Def: any,
	Abilities: { any },
	Timers: BossRules.AbilityTimers,
	Phases: BossRules.BossPhaseState,
	Busy: boolean,
}

local brains: { [number]: Brain } = {}
local generation = 0 -- sube al reiniciar: las rutinas en curso de la partida anterior se cortan
local current: number? = nil -- el jefe que se muestra en el HUD
local paused = false -- en Game Over los jefes se quedan quietos (como el resto de la horda)

local function now(): number
	return os.clock()
end

local function alive(brain: Brain, gen: number): boolean
	return not paused
		and gen == generation
		and brains[brain.Id] == brain
		and EnemyService.Get(brain.Id) ~= nil
end

local function setState(brain: Brain, state: string)
	if current == brain.Id then
		workspace:SetAttribute("JefeEstado", state)
	end
end

local function clearHud()
	current = nil
	workspace:SetAttribute("JefeNombre", nil)
	workspace:SetAttribute("JefeVida", nil)
	workspace:SetAttribute("JefeVidaMax", nil)
	workspace:SetAttribute("JefeEstado", nil)
end

local function nearestPlayer(position: Vector3): (EnemyService.Target?, number)
	local best: EnemyService.Target? = nil
	local bestDistance = math.huge
	for _, target in EnemyService.Players() do
		local distance = Mathf.Flat(target.Position - position).Magnitude
		if distance < bestDistance then
			best, bestDistance = target, distance
		end
	end
	return best, bestDistance
end

-- --------------------------------------------------------------- habilidades

local function summon(brain: Brain, ability: any)
	local boss = EnemyService.Get(brain.Id)
	if boss == nil or ability.summon == nil then
		return
	end
	local radius = boss.BodyRadius + Units.ToStuds(2)
	for i = 1, ability.summonCount do
		local angle = ((i - 1) / ability.summonCount) * math.pi * 2
		local at = Vector2.new(
			boss.Position.X + math.cos(angle) * radius,
			boss.Position.Z + math.sin(angle) * radius
		)
		EnemyService.Spawn(ability.summon, boss.HealthScale, at) -- cuentan para cerrar la ronda (EnemyService.Alive)
	end
end

-- Hacia el jugador de pie más cercano si está a su alcance; si no, hacia el portón.
local function chargeDirection(boss: EnemyService.Enemy, ability: any): Vector2
	local target, distance = nearestPlayer(boss.Position)
	local goal: Vector3
	if target and BossRules.ChargeTargetsPlayer(distance, Units.ToStuds(ability.chargeRange)) then
		goal = target.Position
	else
		goal = EnemyService.Gate()
	end
	local flat = Mathf.Normalize(Mathf.Flat(goal - boss.Position))
	if flat.Magnitude < 0.5 then
		return Vector2.new(0, -1)
	end
	return Vector2.new(flat.X, flat.Z)
end

local function charge(brain: Brain, ability: any)
	local gen = generation
	brain.Busy = true
	EnemyService.SetControlled(brain.Id, true)
	task.spawn(function()
		-- Aviso: se detiene y apunta (la dirección se sigue corrigiendo).
		setState(brain, "aviso")
		local direction = Vector2.new(0, -1)
		local t = 0
		while t < ability.telegraphSeconds and alive(brain, gen) do
			local boss = EnemyService.Get(brain.Id)
			if boss then
				direction = chargeDirection(boss, ability)
			end
			t += RunService.Heartbeat:Wait()
		end
		-- Embestida: línea recta a gran velocidad; daña una vez a cada jugador que atropella.
		setState(brain, "embiste")
		local hit: { [Player]: boolean } = {}
		local remaining = ability.chargeSeconds
		while remaining > 0 and alive(brain, gen) do
			local dt = RunService.Heartbeat:Wait()
			remaining -= dt
			EnemyService.MoveForced(brain.Id, direction * Units.ToStuds(ability.chargeSpeed) * dt)
			local boss = EnemyService.Get(brain.Id)
			if boss then
				local reach = boss.BodyRadius + Units.ToStuds(0.8)
				for _, target in EnemyService.Players() do
					if
						not hit[target.Player]
						and Mathf.Flat(target.Position - boss.Position).Magnitude <= reach
					then
						hit[target.Player] = true
						PlayerLife.Damage(target.Player, ability.chargeDamage)
					end
				end
			end
		end
		if gen == generation then
			EnemyService.SetControlled(brain.Id, false)
			brain.Busy = false
			setState(brain, "")
		end
	end)
end

local function shoot(brain: Brain, ability: any)
	local gen = generation
	task.spawn(function()
		for i = 1, ability.burst do
			if not alive(brain, gen) then
				return
			end
			local boss = EnemyService.Get(brain.Id)
			local target = if boss then nearestPlayer(boss.Position) else nil
			if boss and target then
				local root = target.Player.Character
					and target.Player.Character:FindFirstChild("HumanoidRootPart")
				local velocity = if root and root:IsA("BasePart")
					then root.AssemblyLinearVelocity
					else Vector3.zero
				local origin = boss.Position + Vector3.new(0, Units.ToStuds(1.2), 0)
				ProjectileService.Launch(
					origin,
					target.Position,
					velocity,
					ability.projectileSpeed,
					BossBrain.ProjectileSize,
					ability.projectileDamage,
					false,
					true
				)
			end
			if i < ability.burst then
				task.wait(ability.burstSpacing)
			end
		end
	end)
end

-- Resucitar: lo llama EnemyService cuando la vida de un enemigo llega a 0.
local function tryRevive(id: number): number?
	local brain = brains[id]
	if brain == nil or brain.Phases.ReviveUsed then
		return nil
	end
	local boss = EnemyService.Get(id)
	if boss == nil then
		return nil
	end
	for _, ability in brain.Abilities do
		if ability.kind == "Revive" then
			brain.Phases.ReviveUsed = true
			EnemyService.SetInvulnerable(id, ability.reviveInvulnerableSeconds)
			print(`[Jefe] ¡{brain.Def.displayName} se levanta!`)
			return BossRules.ReviveHealth(boss.MaxHealth, ability)
		end
	end
	return nil
end

-- --------------------------------------------------------------- ciclo

local function begin(id: number, def: any)
	local abilities = def.abilities or {}
	if #abilities == 0 then
		return
	end
	local brain: Brain = {
		Id = id,
		Def = def,
		Abilities = abilities,
		Timers = BossRules.AbilityTimers.new(#abilities),
		Phases = BossRules.BossPhaseState.new(),
		Busy = false,
	}
	-- Las habilidades con intervalo empiezan tras la mitad de su espera, para no atacar nada más aparecer.
	for i, ability in abilities do
		brain.Timers:Schedule(i, now(), ability.interval * 0.5)
	end
	brains[id] = brain
	current = id
	workspace:SetAttribute("JefeNombre", def.displayName)
	workspace:SetAttribute("JefeEstado", "")
	local tier = if def.tier == "MiniBoss" then "minijefe" else "jefe"
	print(`[Jefe] ¡Llegó el {tier}: {def.displayName}!`)
end

local function step()
	if paused then
		return
	end
	local t = now()
	for id, brain in brains do
		local boss = EnemyService.Get(id)
		if boss == nil then
			brains[id] = nil
			if current == id then
				clearHud()
			end
			continue
		end
		if current == id then
			workspace:SetAttribute("JefeVida", boss.Health)
			workspace:SetAttribute("JefeVidaMax", boss.MaxHealth)
		end
		local fraction = EnemyService.HealthFraction(id)
		for i, ability in brain.Abilities do
			if ability.kind == "Enrage" then
				if BossRules.Triggered(ability, fraction) and brain.Phases:TryFireOnce(i) then
					EnemyService.Enrage(id, ability.speedBonus, ability.damageBonus)
					print(`[Jefe] {brain.Def.displayName} se enfurece`)
				end
				continue
			end
			if ability.kind == "Revive" or brain.Busy then
				continue
			end
			if not BossRules.IsActive(ability, fraction) or not brain.Timers:Due(i, t) then
				continue
			end
			brain.Timers:Schedule(i, t, ability.interval)
			if ability.kind == "Charge" then
				charge(brain, ability)
			elseif ability.kind == "Summon" then
				summon(brain, ability)
			elseif ability.kind == "Shoot" then
				shoot(brain, ability)
			end
		end
	end
end

-- Game Over: no usan habilidades y las que estaban en curso (embestida, ráfaga) se cortan.
function BossBrain.SetPaused(value: boolean)
	paused = value
end

-- Corta todo (reiniciar la partida).
function BossBrain.Clear()
	generation += 1
	paused = false
	table.clear(brains)
	clearHud()
end

function BossBrain.Start()
	EnemyService.Spawned:Connect(begin)
	EnemyService.SetLethalHandler(tryRevive)
	RunService.Heartbeat:Connect(step)
end

return BossBrain
