--!strict
-- Cuentas del kit de Frieren que no están en los datos: la carga del Zoltraak medida con dos horas del servidor y
-- la aceleración de las otras habilidades durante el pulso.
-- Traducido de Assets/Scripts/Gameplay/Player/ZoltraakCaster.cs (Tick y Fire), Player/ManaPulseEffect.cs y
-- Player/PlayerAbilities.cs (Update, CooldownBoost) (Unity), sin los bonos del árbol (fase 5, kit base).

local Data = script.Parent.Parent.Data
local StaffDefinition = require(Data.StaffDefinition)
local ZoltraakCharge = require(script.Parent.ZoltraakCharge)

local FrierenKit = {}

FrierenKit.PulseTickSeconds = 0.25 -- cada cuánto el pulso ralentiza a los del radio (ManaPulseEffect.TickSeconds)
FrierenKit.MaxChargeHold = 10 -- segundos: una carga sin soltar más tiempo que esto se corta (red caída, trampa)

export type Blast = {
	Damage: number,
	Radius: number, -- metros
}

-- Fracción de carga (0 a 1) tras mantener `heldSeconds` una carga de `chargeSeconds` (Begin, Tick y Release).
function FrierenKit.ChargeFraction(chargeSeconds: number, heldSeconds: number): number
	local charge = ZoltraakCharge.new()
	charge:Begin(chargeSeconds)
	charge:Tick(math.max(0, heldSeconds))
	return charge:Release()
end

-- Daño y radio del Zoltraak con esa carga y el nivel de Poder de la estación (0 si no se da). El Poder no cambia el
-- radio.
function FrierenKit.Zoltraak(staff: any, fraction: number, powerLevel: number?): Blast
	return {
		Damage = StaffDefinition.ZoltraakDamageAt(staff, powerLevel or 0, fraction),
		Radius = StaffDefinition.ZoltraakRadiusAt(staff, fraction),
	}
end

-- Segundos extra de recarga que gana cada habilidad (menos el pulso) mientras el pulso está activo.
function FrierenKit.PulseSpeedUp(dt: number, boost: number): number
	return dt * (boost - 1)
end

return FrierenKit
