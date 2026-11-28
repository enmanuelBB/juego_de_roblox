--!strict
-- Hacia dónde sale un rayo que nace en el arma (no en la cámara) para pasar por el punto de la mira.
-- Traducido de Assets/Scripts/Core/Data/BeamAim.cs (Unity).

local Mathf = require(script.Parent.Parent.Util.Mathf)

local BeamAim = {}

-- Del origen (el bastón) al punto que marca la mira, con su altura: si se apunta arriba sube, si se apunta al
-- suelo baja. Si ese punto está encima del arma o detrás de ella (en tercera persona la mira puede tocar algo
-- entre la cámara y el jugador), sale en la dirección de la mira.
function BeamAim.Direction(origin: Vector3, target: Vector3, aimDirection: Vector3): Vector3
	local direction = target - origin
	if direction:Dot(direction) < 0.01 or direction:Dot(aimDirection) <= 0 then
		return Mathf.Normalize(aimDirection)
	end
	return Mathf.Normalize(direction)
end

return BeamAim
