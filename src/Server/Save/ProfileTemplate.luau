--!strict
-- Plantilla del perfil de un jugador (lo que se guarda con ProfileStore). La estructura y sus motivos están en
-- docs/GUARDADO.md. Regla: cualquier cambio de forma sube `Version` y agrega el paso en ProfileMigrations.
-- Todas las fechas son os.time() (segundos UTC).

local ProfileTemplate = {}

ProfileTemplate.Version = 1

-- D65: los tres personajes de Unity son gratis desde el principio (Frieren es "maga").
ProfileTemplate.StartingCharacters = { "alucard", "guts", "maga" }
ProfileTemplate.DefaultCharacter = "alucard"
ProfileTemplate.DefaultSkin = "default"

-- Topes de las listas que crecen solas (un perfil no puede crecer sin límite).
ProfileTemplate.MaxGachaHistory = 50
ProfileTemplate.MaxPurchases = 200
ProfileTemplate.MaxDupes = 4 -- D65

-- Cómo se consiguió un personaje.
ProfileTemplate.ObtainedBy = { start = true, mission = true, gacha = true, event = true }

-- Un personaje recién conseguido.
function ProfileTemplate.NewCharacter(now: number, obtainedBy: string): { [string]: any }
	return {
		obtainedAt = now,
		obtainedBy = obtainedBy,
		-- Progreso (la forma que usan Progression y SkillTreeRules)
		level = 1,
		xp = 0,
		abilityRanks = { 0, 0, 0 }, -- Q, E, F
		bleedLevel = 1,
		skillPoints = 0,
		skillNodes = {}, -- ids del árbol, en orden de compra
		dupes = 0, -- D65: copias repetidas del personaje (0 a 4)
		-- Apariencia (D59, D60)
		skins = { ProfileTemplate.DefaultSkin },
		selectedSkin = ProfileTemplate.DefaultSkin,
		useAvatar = false, -- true = juega con su avatar + objetos característicos
		-- Equipo (D58, en diseño): casilla → uid de inventory.artifacts
		equipment = {},
	}
end

-- Un perfil nuevo. Cada llamada devuelve tablas nuevas (nunca compartidas entre jugadores).
function ProfileTemplate.New(now: number): { [string]: any }
	local characters = {}
	for _, id in ProfileTemplate.StartingCharacters do
		characters[id] = ProfileTemplate.NewCharacter(now, "start")
	end
	return {
		version = ProfileTemplate.Version,
		account = { level = 1, xp = 0, createdAt = now, lastLoginAt = now, playSeconds = 0 },
		-- El oro y las mejoras de arma son de la partida (D55, D65): no se guardan.
		currency = { gems = 0, coins = 0, dupePoints = 0, prestigeCoins = 0 },
		prestigeNodes = {}, -- en duda (D65); se mantiene mientras se decide
		characters = characters,
		selectedCharacter = ProfileTemplate.DefaultCharacter,
		inventory = {
			materials = {}, -- id del material → cantidad (D57)
			artifacts = {}, -- { uid, id, ... } (D58, forma final pendiente)
			nextArtifactUid = 1,
		},
		gacha = {
			characterPity = 0, -- D65: los contadores nunca se borran entre temporadas
			skinPity = 0,
			skinTarget = "", -- "" = la skin de temporada
			totalPulls = 0,
			history = {}, -- las últimas MaxGachaHistory tiradas: { at, banner, result }
		},
		zones = { defeatedMainBoss = {} }, -- id de zona → true
		records = { overtimeSeconds = {}, endlessRound = {} }, -- id de zona → mejor marca
		daily = { day = 0, missions = {}, dailyModeDone = false, playSeconds = 0, playRewardsClaimed = {} },
		weekly = { week = 0, missions = {}, weeklyModeClaimed = false },
		boosts = {}, -- { kind, multiplier, remainingSeconds } (BoostRules)
		firstClears = {}, -- id de zona → true
		purchases = {}, -- ids de compras con Robux ya entregadas (las últimas MaxPurchases)
	}
end

return ProfileTemplate
