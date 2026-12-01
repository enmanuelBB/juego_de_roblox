--!strict
-- Lo que comparten los kits del servidor (fase 5): la hora, las habilidades del personaje con sus cargas, el
-- multiplicador de daño de prueba de Studio y el tipo de la interfaz de un kit.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared.Data.GameData)
local AbilityDefinition = require(Shared.Data.AbilityDefinition)
local AbilityCharges = require(Shared.Rules.AbilityCharges)
local UpgradePreview = require(Shared.Rules.UpgradePreview)
local WeaponDefinition = require(Shared.Data.WeaponDefinition)

local Common = {}

Common.FireTolerance = 0.05 -- segundos de margen en la cadencia (jitter de la red)

export type Setter = (name: string, value: any) -> ()
export type StopReason = "reset" | "switch" | "downed"
-- Niveles de las mejoras de arma de la partida (D65, fase 6): se compran en la estación y vuelven a 0 al reiniciar.
export type Levels = { FireRate: number, Reload: number, Damage: number, Bleed: number }

-- La interfaz común: PlayerCombat valida los tipos, el tope de peticiones, que la partida haya empezado y que el
-- jugador no esté caído, y después llama al kit. Lo que no aplica a un personaje no hace nada.
export type Kit = {
	Fire: (self: any, t: number, origin: Vector3, direction: Vector3, enemyId: number?) -> (),
	Charge: (
		self: any,
		t: number,
		phase: string,
		origin: Vector3?,
		direction: Vector3?,
		point: Vector3?
	) -> (),
	Cast: (self: any, t: number, slot: number, origin: Vector3?, direction: Vector3?, target: any) -> (),
	Reload: (self: any, t: number) -> (),
	Step: (self: any, t: number, dt: number) -> (),
	Publish: (self: any, t: number, set: Setter) -> (),
	Stop: (self: any, reason: StopReason) -> (),
	CanAct: (self: any, t: number) -> boolean,
	Charges: (self: any) -> { AbilityCharges.AbilityCharges },
	Ranks: (self: any) -> { number },
	Weapon: (self: any) -> any,
	UpgradeLevel: (self: any, kind: string) -> number,
	Upgrade: (self: any, kind: string) -> boolean, -- no cobra: lo hace WeaponUpgrades
	SetRanks: (self: any, ranks: { number }, bleedLevel: number) -> (),
}

function Common.NewLevels(): Levels
	return { FireRate = 0, Reload = 0, Damage = 0, Bleed = 0 }
end

-- Sube un nivel si el arma tiene esa mejora y no está al tope. True si subió.
function Common.LevelUp(levels: Levels, weapon: any, kind: string): boolean
	if not table.find(UpgradePreview.Kinds(weapon), kind :: any) then
		return false
	end
	local current = (levels :: any)[kind] :: number
	if current >= WeaponDefinition.GetUpgrade(weapon, kind :: any).maxLevel then
		return false
	end
	(levels :: any)[kind] = current + 1
	return true
end

function Common.Now(): number
	return workspace:GetServerTimeNow()
end

-- Definiciones de Q, E y F del personaje.
function Common.Abilities(characterId: string): { any }
	local abilities = {}
	for slot, id in GameData.Character(characterId).abilities do
		abilities[slot] = GameData.Ability(id)
	end
	return abilities
end

-- Una carga por habilidad con el enfriamiento de su rango (mínimo rango 1 para tener un número).
-- `override[slot]` reemplaza el enfriamiento (el rayo de maná usa el del bastón).
function Common.Charges(
	abilities: { any },
	ranks: { number },
	t: number,
	override: { [number]: number }?
): { AbilityCharges.AbilityCharges }
	local charges = {}
	for slot = 1, 3 do
		local c = AbilityCharges.new()
		local ability = abilities[slot]
		local cooldown = if override and override[slot]
			then override[slot]
			elseif ability then AbilityDefinition.CooldownAt(ability, math.max(1, ranks[slot]))
			else 0
		c:Configure(1, cooldown, t)
		charges[slot] = c
	end
	return charges
end

-- Rangos nuevos a mitad de partida (fase 6, proyecto 2): cambia el enfriamiento de cada habilidad sin llenar ni
-- vaciar sus cargas (la que se está recargando termina igual; las siguientes usan el tiempo nuevo).
function Common.ApplyRanks(
	charges: { AbilityCharges.AbilityCharges },
	abilities: { any },
	ranks: { number },
	override: { [number]: number }?
)
	for slot = 1, 3 do
		local ability = abilities[slot]
		local cooldown = if override and override[slot]
			then override[slot]
			elseif ability then AbilityDefinition.CooldownAt(ability, math.max(1, ranks[slot]))
			else 0
		charges[slot]:SetRecharge(cooldown)
	end
end

-- Hora del servidor en que vuelve a estar lista la habilidad (0 si lo está), para el atributo ListoEn<slot>.
function Common.ReadyAt(charges: AbilityCharges.AbilityCharges, t: number): number
	return if charges:Available(t) > 0 then 0 else t + charges:RechargeRemaining(t)
end

-- Solo en Studio: workspace.MultiplicadorDanoDePrueba multiplica el daño del arma (para probar jefes sin el árbol).
function Common.TestDamage(damage: number): number
	local multiplier = workspace:GetAttribute("MultiplicadorDanoDePrueba")
	if RunService:IsStudio() and type(multiplier) == "number" and multiplier > 0 then
		return math.max(1, math.floor(damage * multiplier))
	end
	return damage
end

return Common
