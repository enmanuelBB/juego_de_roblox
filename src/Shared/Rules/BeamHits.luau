--!strict
-- A quién toca un rayo que atraviesa enemigos: los cuerpos que entran en su grosor, del más cercano al más lejano.
-- Traducido de Assets/Scripts/Gameplay/Player/PiercingBeam.cs (Unity): un SphereCast del grosor del rayo más un
-- OverlapSphere en el origen (los que ya tocan el bastón también cuentan). La pared que lo corta la decide quien
-- llama, acortando `length`. Solo geometría: los puntos y radios se pasan desde fuera.

local Mathf = require(script.Parent.Parent.Util.Mathf)

local BeamHits = {}

-- Índices (en `points`) de los cuerpos que toca el rayo, ordenados por la distancia a lo largo del rayo.
function BeamHits.Along(
	origin: Vector3,
	direction: Vector3,
	length: number,
	radius: number,
	points: { Vector3 },
	radii: { number }
): { number }
	local dir = Mathf.Normalize(direction)
	if dir.Magnitude < 0.5 then
		return {}
	end
	local hits: { number } = {}
	local along: { [number]: number } = {}
	for i, point in points do
		local reach = radius + (radii[i] or 0)
		local offset = point - origin
		local projection = offset:Dot(dir)
		local touching
		if projection < 0 then
			touching = offset.Magnitude <= reach -- detrás del origen: solo si ya lo toca
		elseif projection > length then
			touching = (point - (origin + dir * length)).Magnitude <= reach -- más allá: solo si toca la punta
		else
			touching = (offset - dir * projection).Magnitude <= reach
		end
		if touching then
			table.insert(hits, i)
			along[i] = projection
		end
	end
	table.sort(hits, function(a, b)
		return along[a] < along[b]
	end)
	return hits
end

return BeamHits
