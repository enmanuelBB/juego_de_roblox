--!strict
-- Reglas del dash del espadachín. Solo geometría.
-- Traducido de Assets/Scripts/Core/Data/DashRules.cs (Unity).

local Mathf = require(script.Parent.Parent.Util.Mathf)

local DashRules = {}

local MIN_INPUT_SQR = 0.01 -- 0,1 al cuadrado

-- Dirección plana y normalizada del dash: la entrada de movimiento si la hay; si no, hacia donde mira.
-- Cero si no hay ninguna.
function DashRules.Direction(moveInput: Vector3, aimForward: Vector3): Vector3
	local move = Mathf.Flat(moveInput)
	if move:Dot(move) >= MIN_INPUT_SQR then
		return Mathf.Normalize(move)
	end

	local aim = Mathf.Flat(aimForward)
	return if aim:Dot(aim) > 1e-6 then Mathf.Normalize(aim) else Vector3.zero
end

return DashRules
