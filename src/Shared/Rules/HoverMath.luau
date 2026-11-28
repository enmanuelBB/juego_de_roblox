--!strict
-- Levitar de la maga: altura sobre el suelo con un balanceo suave. Solo visual (lo usa el cliente).
-- Traducido de Assets/Scripts/Core/Data/HoverMath.cs (Unity).

local HoverMath = {}

-- Altura (m) en el instante `time`. Sin altura (0 o menos) no levita: devuelve 0 aunque haya balanceo.
function HoverMath.Offset(time: number, height: number, bob: number, period: number): number
	if height <= 0 then
		return 0
	end

	return height + bob * math.sin(2 * math.pi * time / math.max(0.1, period))
end

return HoverMath
