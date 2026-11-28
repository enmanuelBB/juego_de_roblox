--!strict
-- Zonas del juego (decisión D61 de notas/DECISIONES.md del repo de Unity). No vienen de Unity: son propias de Roblox.
-- Cada zona tiene su ambientación, su set de oleadas, un multiplicador de vida (cada una más difícil que la anterior)
-- y 3 jefes, en las rondas 5, 10 y 15; el de la 15 es el jefe principal. Vencer al jefe principal de una zona abre
-- la siguiente.
--
-- PROVISIONAL: los nombres, el orden y los jefes. Hasta diseñar los jefes propios de cada zona se usan los 4 jefes y
-- minijefes de Unity (Embestidor, Coloso, Invocador, Tirador), con el de la ronda 15 siempre de nivel "jefe".

export type Zone = {
	id: string,
	displayName: string,
	theme: string, -- ambientación: la de cada personaje actual
	waveSet: string, -- id del set de oleadas (GameData.WaveSet)
	healthMultiplier: number, -- vida de los enemigos en esta zona
	bosses: { [number]: string }, -- ronda → id del enemigo (GameData.Enemy)
	unlockedBy: string?, -- zona cuyo jefe principal hay que vencer para abrir esta (nil = abierta desde el inicio)
}

local ZONES: { [string]: Zone } = {
	zona_vampiro = {
		id = "zona_vampiro",
		displayName = "Zona del vampiro",
		theme = "vampiro",
		waveSet = "waves_default",
		healthMultiplier = 1,
		bosses = { [5] = "mini_embestidor", [10] = "mini_coloso", [15] = "boss_invocador" },
		unlockedBy = nil,
	},
	zona_maga = {
		id = "zona_maga",
		displayName = "Zona de la maga",
		theme = "maga",
		waveSet = "waves_default",
		healthMultiplier = 1.75,
		bosses = { [5] = "mini_coloso", [10] = "mini_embestidor", [15] = "boss_tirador" },
		unlockedBy = "zona_vampiro",
	},
	zona_espadachin = {
		id = "zona_espadachin",
		displayName = "Zona del espadachín",
		theme = "espadachin",
		waveSet = "waves_default",
		healthMultiplier = 3,
		bosses = { [5] = "mini_embestidor", [10] = "boss_invocador", [15] = "boss_tirador" },
		unlockedBy = "zona_maga",
	},
}

local Zones = {}

-- Orden de las zonas (de la más fácil a la más difícil).
Zones.Order = { "zona_vampiro", "zona_maga", "zona_espadachin" }

function Zones.Get(id: string): Zone?
	return ZONES[id]
end

-- ¿Puede jugar esta zona alguien que venció a los jefes principales de `defeatedMainBosses` (zona → true)?
function Zones.IsUnlocked(zoneId: string, defeatedMainBosses: { [string]: boolean }): boolean
	local zone = ZONES[zoneId]
	if zone == nil then
		return false
	end
	return zone.unlockedBy == nil or defeatedMainBosses[zone.unlockedBy] == true
end

-- En un grupo, todos tienen que tener la zona abierta.
function Zones.CanGroupPlay(zoneId: string, members: { { [string]: boolean } }): boolean
	for _, defeated in members do
		if not Zones.IsUnlocked(zoneId, defeated) then
			return false
		end
	end
	return true
end

return Zones
