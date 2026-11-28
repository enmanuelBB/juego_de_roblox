--!nocheck
-- (Sin revisión de tipos: son datos. Los tipos se revisan en los módulos que los usan, ver GameData.)
-- GENERADO por tools/convertir_assets.py desde Assets/Data/Waves/ del proyecto de Unity.
-- No editar a mano: cambiar el asset en Unity (o el conversor) y volver a generar.

return {
	waves_default = {
		_class = "WaveSet",
		_asset = "Waves_Default.asset",
		packRows = 2,
		packRowMin = 3,
		packRowMax = 5,
		packSpacing = 2.5,
		bosses = {
			{
				wave = 5,
				boss = "mini_embestidor",
			},
			{
				wave = 10,
				boss = "boss_invocador",
			},
			{
				wave = 15,
				boss = "mini_coloso",
			},
			{
				wave = 20,
				boss = "boss_tirador",
			},
		},
		bossCycleLength = 20,
		healthMultiplierPerWave = 0.15,
		extraEnemiesPerWave = 1,
		infiniteSpawnInterval = 2.5,
		id = "waves_default",
		waves = {
			{
				spawnInterval = 3,
				waveName = "Oleada 1",
				enemyGroups = {
					{
						count = 20,
						enemy = "enemy_normal",
					},
				},
			},
			{
				spawnInterval = 3,
				waveName = "Oleada 2",
				enemyGroups = {
					{
						count = 28,
						enemy = "enemy_normal",
					},
					{
						count = 8,
						enemy = "enemy_flyer",
					},
				},
			},
			{
				spawnInterval = 3,
				waveName = "Oleada 3",
				enemyGroups = {
					{
						count = 24,
						enemy = "enemy_normal",
					},
					{
						count = 6,
						enemy = "enemy_tank",
					},
					{
						count = 6,
						enemy = "enemy_flyer",
					},
					{
						count = 4,
						enemy = "enemy_shooter",
					},
				},
			},
		},
	},
}
