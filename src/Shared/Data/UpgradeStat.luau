--!strict
-- Configuración de una mejora: cuánto cambia el stat por nivel y cuánto cuesta cada nivel.
-- Traducido de la clase UpgradeStat en Assets/Scripts/Core/Data/UpgradeType.cs (Unity).

local Mathf = require(script.Parent.Parent.Util.Mathf)

export type UpgradeStat = {
	step: number, -- cuánto cambia el stat por nivel (resta en cadencia y recarga, suma en daño)
	limit: number, -- límite del stat (no aplica al daño)
	basePrice: number,
	priceIncrease: number,
	priceGrowth: number, -- > 0: precio exponencial basePrice × crecimiento^nivel (priceIncrease se ignora)
	maxLevel: number,
}

local UpgradeStat = {}

-- Precio de subir DESDE el nivel indicado al siguiente. Redondeado a la decena en el modo exponencial.
function UpgradeStat.PriceAt(stat: UpgradeStat, level: number): number
	if stat.priceGrowth <= 0 then
		return stat.basePrice + level * stat.priceIncrease
	end

	local exact = stat.basePrice * stat.priceGrowth ^ level
	return Mathf.RoundToInt(exact / 10) * 10
end

return UpgradeStat
