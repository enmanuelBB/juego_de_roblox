--!strict
-- Arma la composición de cada oleada a partir de un WaveSet (datos de GameData.WaveSet o GameData.New("WaveSet")).
-- Traducido de Assets/Scripts/Core/Data/WaveBuilder.cs (Unity).
-- Diferencias con C#: las oleadas se numeran desde 1 (Build(set, 1) es la primera; en C#, el índice 0) y los
-- enemigos son ids (texto), como en los datos convertidos.

local WaveBuilder = {}

-- Cuántos enemigos de un tipo faltan por aparecer en una oleada.
export type WaveGroup = {
	Enemy: string?,
	Count: number,
}

-- Lo que hay que hacer aparecer en una oleada concreta.
export type WavePlan = {
	Groups: { WaveGroup },
	SpawnInterval: number,
	HealthScale: number,
	Boss: string?, -- jefe o minijefe que sale al inicio de esta oleada (nil si no toca)
}

local function addGroups(target: { WaveGroup }, wave: any, extraPerGroup: number)
	if wave.enemyGroups == nil then
		return
	end
	for _, group in wave.enemyGroups do
		table.insert(target, { Enemy = group.enemy, Count = group.count + extraPerGroup })
	end
end

-- waveNumber: número de la oleada, desde 1.
function WaveBuilder.Build(set: any, waveNumber: number): WavePlan
	local plan: WavePlan = { Groups = {}, SpawnInterval = 0, HealthScale = 1, Boss = nil }
	if set == nil or set.waves == nil or #set.waves == 0 then
		return plan
	end

	local defined = #set.waves
	if waveNumber <= defined then
		local wave = set.waves[waveNumber]
		addGroups(plan.Groups, wave, 0)
		plan.SpawnInterval = wave.spawnInterval
	else
		-- Pasada la última oleada definida, se usa como plantilla y se le suman enemigos.
		local wavesPastEnd = waveNumber - defined
		addGroups(plan.Groups, set.waves[defined], set.extraEnemiesPerWave * wavesPastEnd)
		plan.SpawnInterval = set.infiniteSpawnInterval
		plan.HealthScale = 1 + set.healthMultiplierPerWave * wavesPastEnd
	end

	plan.Boss = WaveBuilder.BossFor(set, waveNumber)
	return plan
end

-- El jefe de una oleada (número desde 1), o nil. Si hay ciclo, pasada su longitud se repite.
function WaveBuilder.BossFor(set: any, waveNumber: number): string?
	if set == nil or set.bosses == nil or waveNumber < 1 then
		return nil
	end

	local number = waveNumber
	if set.bossCycleLength > 0 and number > set.bossCycleLength then
		number = (number - 1) % set.bossCycleLength + 1
	end
	for _, entry in set.bosses do
		if entry.wave == number and entry.boss ~= nil then
			return entry.boss
		end
	end
	return nil
end

local function find(groups: { WaveGroup }, enemy: string?): WaveGroup?
	for _, group in groups do
		if group.Enemy == enemy then
			return group
		end
	end
	return nil
end

-- Suma los grupos extra a los base, juntando los del mismo tipo de enemigo.
function WaveBuilder.Merge(baseGroups: { WaveGroup }, extraGroups: { WaveGroup }): { WaveGroup }
	local result: { WaveGroup } = {}
	for _, group in baseGroups do
		table.insert(result, { Enemy = group.Enemy, Count = group.Count })
	end
	for _, extra in extraGroups do
		local existing = find(result, extra.Enemy)
		if existing then
			existing.Count += extra.Count
		else
			table.insert(result, { Enemy = extra.Enemy, Count = extra.Count })
		end
	end
	return result
end

-- Orden de aparición con los tipos intercalados (uno de cada grupo por vuelta), para que las manadas salgan mixtas.
function WaveBuilder.Interleave(groups: { WaveGroup }?): { string }
	local order: { string } = {}
	if groups == nil then
		return order
	end

	local longest = 0
	for _, group in groups do
		if group.Enemy ~= nil and group.Count > longest then
			longest = group.Count
		end
	end
	for round = 1, longest do
		for _, group in groups do
			local enemy = group.Enemy
			if enemy ~= nil and round <= group.Count then
				table.insert(order, enemy)
			end
		end
	end
	return order
end

-- Lo que falta por aparecer desde la posición `fromIndex` (desde 1), agrupado por tipo
-- (al saltar una oleada pasa a la siguiente).
function WaveBuilder.CountRemaining(order: { string }?, fromIndex: number): { WaveGroup }
	local remaining: { WaveGroup } = {}
	if order == nil then
		return remaining
	end
	for i = math.max(1, fromIndex), #order do
		local existing = find(remaining, order[i])
		if existing then
			existing.Count += 1
		else
			table.insert(remaining, { Enemy = order[i], Count = 1 })
		end
	end
	return remaining
end

return WaveBuilder
