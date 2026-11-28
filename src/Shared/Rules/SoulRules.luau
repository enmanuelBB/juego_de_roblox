--!strict
-- Reglas de las almas del espadachín: cuánto curan y cuándo se recogen.
-- Traducido de Assets/Scripts/Core/Data/SoulRules.cs (Unity).

local Mathf = require(script.Parent.Parent.Util.Mathf)

local SoulRules = {}

-- Vida que cura un alma: fracción de la vida máxima (x multiplicador si viene de un jefe).
-- Mínimo 1; 0 si la fracción es ≤ 0.
function SoulRules.HealAmount(
	maxHealth: number,
	fraction: number,
	isBoss: boolean,
	bossMultiplier: number
): number
	if fraction <= 0 then
		return 0
	end

	local amount = maxHealth * fraction * (if isBoss then bossMultiplier else 1)
	return math.max(1, Mathf.RoundToInt(amount))
end

-- ¿Está el alma al alcance del jugador? Distancia horizontal ≤ radio; la altura no cuenta.
function SoulRules.IsWithinReach(playerPosition: Vector3, soulPosition: Vector3, radius: number): boolean
	local dx = soulPosition.X - playerPosition.X
	local dz = soulPosition.Z - playerPosition.Z
	return dx * dx + dz * dz <= radius * radius + 1e-6
end

return SoulRules
