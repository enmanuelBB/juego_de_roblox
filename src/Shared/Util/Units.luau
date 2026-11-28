--!strict
-- Escala entre Unity y Roblox. Los datos convertidos de Unity (alcances, radios, velocidades, distancias) están en
-- metros; el mundo de Roblox está en studs. Se convierte solo al usarlos en el mundo (posiciones, movimiento,
-- raycasts), nunca en los datos.
-- Decisión D64 de notas/DECISIONES.md del repo de Unity: 1 m = 3,5 studs (un personaje de Roblox mide ~5 studs; con
-- esta escala el vampiro, a 5 m/s, va a 17,5 studs/s, cerca de los 16 que usa Roblox por defecto).

local Units = {}

Units.StudsPerMeter = 3.5

function Units.ToStuds(meters: number): number
	return meters * Units.StudsPerMeter
end

function Units.ToMeters(studs: number): number
	return studs / Units.StudsPerMeter
end

return Units
