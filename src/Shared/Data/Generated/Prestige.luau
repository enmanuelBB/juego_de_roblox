--!nocheck
-- (Sin revisión de tipos: son datos. Los tipos se revisan en los módulos que los usan, ver GameData.)
-- GENERADO por tools/convertir_assets.py desde Assets/Data/Prestige/ del proyecto de Unity.
-- No editar a mano: cambiar el asset en Unity (o el conversor) y volver a generar.

return {
	prestige_tree = {
		_class = "PrestigeTreeDefinition",
		_asset = "Prestige_Tree.asset",
		nodes = {
			{
				id = "doble_filo",
				displayName = "Doble filo",
				description = "En un grupo «Elige» de cada árbol puedes tener 2 opciones: el primero en el que compres una segunda.",
				cost = 10,
			},
			{
				id = "maestria",
				displayName = "Maestría",
				description = "En todos los grupos «Elige» de todos los árboles puedes tener 2 opciones.",
				cost = 40,
			},
			{
				id = "trascendencia",
				displayName = "Trascendencia",
				description = "En todos los grupos «Elige» de todos los árboles puedes tener todas las opciones.",
				cost = 160,
			},
		},
		id = "prestige_tree",
	},
}
