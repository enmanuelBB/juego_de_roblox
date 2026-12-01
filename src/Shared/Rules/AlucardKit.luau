--!strict
-- Cuentas del kit de Alucard (disparo pesado, bala básica con o sin la definitiva y robo de vida).
-- Traducido de Assets/Scripts/Gameplay/Player/PlayerAbilities.cs (FireHeavyBullet, AfterBulletHit y HealFromDamage)
-- (Unity), sin los bonos del árbol: en la fase 3 no se aplican (opción A del diseño; llegan con la ventana del árbol).
-- Los radios quedan en metros, como en los datos.

local Data = script.Parent.Parent.Data
local AbilityDefinition = require(Data.AbilityDefinition)
local WeaponDefinition = require(Data.WeaponDefinition)

local AlucardKit = {}

export type BulletHit = {
	Stacks: number, -- pilas de sangrado para el enemigo golpeado
	Splash: number, -- daño a los vecinos (0 sin la definitiva)
	SplashRadius: number, -- metros
	SplashStacks: number, -- pilas para cada vecino
}

-- Daño del disparo pesado a partir del daño de una bala del arma.
function AlucardKit.HeavyShotDamage(ability: any, bulletDamage: number, rank: number): number
	return AbilityDefinition.DamageFor(ability, bulletDamage, rank)
end

-- Lo que hace una bala básica que pega. `ultimate` es la definición de la definitiva si está activa.
-- `bleedLevel` es el nivel de la mejora de Sangrado; `bulletDamage`, el daño de la bala con su mejora de Daño (si no
-- se da, el del arma en `bleedLevel`, como en la fase 3 cuando todo estaba en nivel 0).
function AlucardKit.BulletHit(
	weapon: any,
	bleedLevel: number,
	ultimate: any?,
	bulletDamage: number?
): BulletHit
	local stacks = WeaponDefinition.BleedPerHitAt(weapon, bleedLevel)
	if ultimate == nil then
		return { Stacks = stacks, Splash = 0, SplashRadius = 0, SplashStacks = 0 }
	end
	return {
		Stacks = AbilityDefinition.BoostedBleed(ultimate, stacks),
		Splash = AbilityDefinition.ExplosionDamageFor(
			ultimate,
			bulletDamage or WeaponDefinition.DamageAt(weapon, bleedLevel)
		),
		SplashRadius = ultimate.explosionRadius,
		SplashStacks = ultimate.explosionBleedStacks,
	}
end

-- Daño directo de una bala con la definitiva, del que sale el robo de vida: la bala más una explosión por cada vecino
-- (AfterBulletHit de Unity). Es el nominal, aunque al enemigo le quedara menos vida o fuera invulnerable.
function AlucardKit.DirectDamage(bulletDamage: number, splashDamage: number, splashTargets: number): number
	return bulletDamage + splashDamage * splashTargets
end

-- Vida que cura la definitiva por el daño hecho (balas y explosiones).
function AlucardKit.LifeSteal(ultimate: any, rank: number, damageDealt: number): number
	return AbilityDefinition.LifeStealFor(ultimate, damageDealt, rank)
end

return AlucardKit
