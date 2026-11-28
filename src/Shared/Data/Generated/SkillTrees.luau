--!nocheck
-- (Sin revisión de tipos: son datos. Los tipos se revisan en los módulos que los usan, ver GameData.)
-- GENERADO por tools/convertir_assets.py desde Assets/Data/Skills/ del proyecto de Unity.
-- No editar a mano: cambiar el asset en Unity (o el conversor) y volver a generar.

return {
	alucard_tree = {
		_class = "SkillTreeDefinition",
		_asset = "Alucard_Tree.asset",
		nodes = {
			{
				connections = {
					"v1",
					"d1",
					"s1",
					"p1",
					"q1",
					"b1",
					"e1",
					"f1",
				},
				isRoot = true,
				half = "None",
				effects = {
					{
						type = "DamagePercent",
						value = 0.05,
					},
				},
				id = "core",
				displayName = "Sed de sangre",
				description = "+5% de daño a todo.",
				cost = 1,
				position = {
					x = 0,
					y = 0,
				},
			},
			{
				connections = {
					"core",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "MaxHealth",
						value = 5,
					},
				},
				id = "v1",
				displayName = "Vitalidad I",
				description = "+5 de vida máxima.",
				cost = 1,
				position = {
					x = -1.6,
					y = -1.5,
				},
			},
			{
				connections = {
					"v1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "MaxHealth",
						value = 5,
					},
				},
				id = "v2",
				displayName = "Vitalidad II",
				description = "+5 de vida máxima.",
				cost = 2,
				position = {
					x = -2.8,
					y = -2.9,
				},
			},
			{
				connections = {
					"v2",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "MaxHealth",
						value = 8,
					},
				},
				id = "v3",
				displayName = "Vitalidad III",
				description = "+8 de vida máxima.",
				cost = 3,
				position = {
					x = -4,
					y = -4.3,
				},
			},
			{
				connections = {
					"v3",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "MaxHealth",
						value = 8,
					},
				},
				id = "v4",
				displayName = "Vitalidad IV",
				description = "+8 de vida máxima.",
				cost = 4,
				position = {
					x = -5.2,
					y = -5.7,
				},
			},
			{
				connections = {
					"v4",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "SecondWind",
						value = 0.3,
					},
				},
				id = "v5",
				displayName = "Segundo aliento",
				description = "Una vez por partida, un golpe que te mataría te deja con el 30% de la vida y 1 s de invulnerabilidad.",
				cost = 10,
				position = {
					x = -6.4,
					y = -7.1,
				},
			},
			{
				connections = {
					"core",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "DamagePercent",
						value = 0.1,
					},
				},
				id = "d1",
				displayName = "Pulso I",
				description = "+10% de daño a todo.",
				cost = 1,
				position = {
					x = 0,
					y = -1.6,
				},
			},
			{
				connections = {
					"d1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "DamagePercent",
						value = 0.1,
					},
				},
				id = "d2",
				displayName = "Pulso II",
				description = "+10% de daño a todo.",
				cost = 2,
				position = {
					x = 0,
					y = -3.2,
				},
			},
			{
				connections = {
					"d2",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "DamagePercent",
						value = 0.1,
					},
				},
				id = "d3",
				displayName = "Pulso III",
				description = "+10% de daño a todo.",
				cost = 2,
				position = {
					x = 0,
					y = -4.8,
				},
			},
			{
				connections = {
					"d3",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "DamagePercent",
						value = 0.1,
					},
				},
				id = "d4",
				displayName = "Pulso IV",
				description = "+10% de daño a todo.",
				cost = 6,
				position = {
					x = -1.3,
					y = -6.2,
				},
			},
			{
				connections = {
					"d3",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "DamagePercent",
						value = 0.1,
					},
				},
				id = "d5",
				displayName = "Pulso V",
				description = "+10% de daño a todo.",
				cost = 6,
				position = {
					x = 1.3,
					y = -6.2,
				},
			},
			{
				connections = {
					"core",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "MoveSpeedPercent",
						value = 0.04,
					},
				},
				id = "s1",
				displayName = "Zancada I",
				description = "+4% de velocidad de movimiento.",
				cost = 1,
				position = {
					x = 1.6,
					y = -1.5,
				},
			},
			{
				connections = {
					"s1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "MoveSpeedPercent",
						value = 0.04,
					},
				},
				id = "s2",
				displayName = "Zancada II",
				description = "+4% de velocidad de movimiento.",
				cost = 2,
				position = {
					x = 2.8,
					y = -2.9,
				},
			},
			{
				connections = {
					"s2",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "MoveSpeedPercent",
						value = 0.04,
					},
				},
				id = "s3",
				displayName = "Zancada III",
				description = "+4% de velocidad de movimiento.",
				cost = 3,
				position = {
					x = 4,
					y = -4.3,
				},
			},
			{
				connections = {
					"s3",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "MoveSpeedPercent",
						value = 0.04,
					},
				},
				id = "s4",
				displayName = "Zancada IV",
				description = "+4% de velocidad de movimiento.",
				cost = 4,
				position = {
					x = 5.2,
					y = -5.7,
				},
			},
			{
				connections = {
					"core",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "FireRatePercent",
						value = 0.05,
					},
				},
				id = "p1",
				displayName = "Gatillo ligero I",
				description = "+5% de cadencia de las pistolas.",
				cost = 2,
				position = {
					x = -3.4,
					y = 0,
				},
			},
			{
				connections = {
					"p1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "FireRatePercent",
						value = 0.05,
					},
				},
				id = "p2",
				displayName = "Gatillo ligero II",
				description = "+5% de cadencia de las pistolas.",
				cost = 4,
				position = {
					x = -5,
					y = 0.8,
				},
			},
			{
				connections = {
					"p1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "MagazineExtra",
						value = 4,
					},
				},
				id = "p3",
				displayName = "Cargador ampliado",
				description = "+4 balas en el cargador de cada pistola (12 → 16).",
				cost = 3,
				position = {
					x = -5,
					y = -0.9,
				},
			},
			{
				connections = {
					"p2",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "ReloadPercent",
						value = 0.1,
					},
				},
				id = "p4",
				displayName = "Recarga rápida I",
				description = "Las pistolas recargan un 10% más rápido.",
				cost = 3,
				position = {
					x = -6.6,
					y = 0.8,
				},
			},
			{
				connections = {
					"p4",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "ReloadPercent",
						value = 0.1,
					},
				},
				id = "p5",
				displayName = "Recarga rápida II",
				description = "Las pistolas recargan un 10% más rápido.",
				cost = 5,
				position = {
					x = -8.2,
					y = 0.8,
				},
			},
			{
				connections = {
					"p5",
				},
				isRoot = false,
				choiceGroup = "pistolas",
				half = "None",
				effects = {
					{
						type = "SilverBullets",
						value = 3,
					},
				},
				id = "po1",
				displayName = "Balas de plata",
				description = "Elige 1. Cada 5.º disparo hace el triple de daño.",
				cost = 7,
				position = {
					x = -9.6,
					y = 2,
				},
			},
			{
				connections = {
					"p5",
				},
				isRoot = false,
				choiceGroup = "pistolas",
				half = "None",
				effects = {
					{
						type = "Ricochet",
						value = 0.5,
					},
				},
				id = "po2",
				displayName = "Rebote",
				description = "Elige 1. Tras un impacto, la bala salta al enemigo más cercano (hasta 6 m) con el 50% del daño y su sangrado.",
				cost = 7,
				position = {
					x = -9.9,
					y = 0.4,
				},
			},
			{
				connections = {
					"p5",
				},
				isRoot = false,
				choiceGroup = "pistolas",
				half = "None",
				effects = {
					{
						type = "RapidFire",
						value = 0.4,
					},
				},
				id = "po3",
				displayName = "Fuego rápido",
				description = "Elige 1. +40% de cadencia, pero las balas hacen un 15% menos de daño.",
				cost = 7,
				position = {
					x = -9.4,
					y = -1.1,
				},
			},
			{
				connections = {
					"core",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "HeavyShotExtraBullets",
						value = 1,
					},
				},
				id = "q1",
				displayName = "Bala gemela (Q)",
				description = "El disparo pesado lanza 2 balas en vez de 1.",
				cost = 3,
				position = {
					x = -2.2,
					y = 1.7,
				},
			},
			{
				connections = {
					"q1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "HeavyShotDamagePercent",
						value = 0.15,
					},
				},
				id = "q2",
				displayName = "Calibre pesado I (Q)",
				description = "+15% de daño del disparo pesado.",
				cost = 4,
				position = {
					x = -3,
					y = 3.3,
				},
			},
			{
				connections = {
					"q2",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "HeavyShotDamagePercent",
						value = 0.15,
					},
				},
				id = "q3",
				displayName = "Calibre pesado II (Q)",
				description = "+15% de daño del disparo pesado.",
				cost = 6,
				position = {
					x = -3,
					y = 4.9,
				},
			},
			{
				connections = {
					"q3",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "HeavyShotDamagePercent",
						value = 0.2,
					},
				},
				id = "q5",
				displayName = "Calibre pesado III (Q)",
				description = "+20% de daño del disparo pesado.",
				cost = 8,
				position = {
					x = -3,
					y = 6.5,
				},
			},
			{
				connections = {
					"q1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "HeavyShotCooldown",
						value = 1.5,
					},
				},
				id = "q4",
				displayName = "Recarga veloz (Q)",
				description = "El disparo pesado se recarga 1,5 s más rápido.",
				cost = 3,
				position = {
					x = -4.6,
					y = 2.5,
				},
			},
			{
				connections = {
					"q4",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "HeavyShotCooldown",
						value = 1,
					},
				},
				id = "q7",
				displayName = "Recarga veloz II (Q)",
				description = "El disparo pesado se recarga 1 s más rápido.",
				cost = 6,
				position = {
					x = -4.6,
					y = 4.1,
				},
			},
			{
				connections = {
					"q7",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "HeavyShotExtraBullets",
						value = 1,
					},
				},
				id = "q6",
				displayName = "Bala triple (Q)",
				description = "El disparo pesado lanza 3 balas.",
				cost = 8,
				position = {
					x = -4.6,
					y = 5.7,
				},
			},
			{
				connections = {
					"q5",
				},
				isRoot = false,
				choiceGroup = "q",
				half = "None",
				effects = {
					{
						type = "HeavyShotExplosive",
						value = 0.6,
					},
				},
				id = "qo1",
				displayName = "Explosiva (Q)",
				description = "Elige 1. El disparo pesado explota: 60% de su daño y 2 pilas de sangrado en 3 m.",
				cost = 8,
				position = {
					x = -4.6,
					y = 7.6,
				},
			},
			{
				connections = {
					"q5",
				},
				isRoot = false,
				choiceGroup = "q",
				half = "None",
				effects = {
					{
						type = "HeavyShotExecute",
						value = 1,
					},
				},
				id = "qo2",
				displayName = "Ejecución (Q)",
				description = "Elige 1. El disparo pesado hace el doble de daño a enemigos con menos del 30% de vida.",
				cost = 8,
				position = {
					x = -3.2,
					y = 8.5,
				},
			},
			{
				connections = {
					"q5",
				},
				isRoot = false,
				choiceGroup = "q",
				half = "None",
				effects = {
					{
						type = "HeavyShotExtraCharges",
						value = 2,
					},
				},
				id = "qo3",
				displayName = "Cargador (Q)",
				description = "Elige 1. +2 cargas: hasta 3 disparos pesados seguidos.",
				cost = 8,
				position = {
					x = -1.8,
					y = 8,
				},
			},
			{
				connections = {
					"core",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "BleedCap",
						value = 1,
					},
				},
				id = "b1",
				displayName = "Herida abierta I",
				description = "+1 al tope de pilas de sangrado de cada enemigo.",
				cost = 2,
				position = {
					x = 0,
					y = 1.8,
				},
			},
			{
				connections = {
					"b1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "BleedCap",
						value = 1,
					},
				},
				id = "b2",
				displayName = "Herida abierta II",
				description = "+1 al tope de pilas de sangrado de cada enemigo.",
				cost = 4,
				position = {
					x = 1.5,
					y = 3.3,
				},
			},
			{
				connections = {
					"b1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "BleedDamageFraction",
						value = 0.02,
					},
				},
				id = "b3",
				displayName = "Sangre espesa I",
				description = "Cada pila de sangrado hace el 12% del daño de una bala (antes 10%).",
				cost = 3,
				position = {
					x = -1.5,
					y = 3.2,
				},
			},
			{
				connections = {
					"b3",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "BleedDamageFraction",
						value = 0.03,
					},
				},
				id = "b4",
				displayName = "Sangre espesa II",
				description = "Cada pila de sangrado hace el 15% del daño de una bala.",
				cost = 5,
				position = {
					x = -1.5,
					y = 4.7,
				},
			},
			{
				connections = {
					"b1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "BleedPerHit",
						value = 1,
					},
				},
				id = "b5",
				displayName = "Desgarro",
				description = "Cada bala deja 1 pila de sangrado más.",
				cost = 7,
				position = {
					x = 0,
					y = 4.4,
				},
			},
			{
				connections = {
					"b5",
				},
				isRoot = false,
				choiceGroup = "sangrado",
				half = "None",
				effects = {
					{
						type = "Hemorrhage",
						value = 5,
					},
				},
				id = "bo1",
				displayName = "Hemorragia",
				description = "Elige 1. Al llegar al tope de pilas, el enemigo recibe de golpe 5 ticks de sangrado.",
				cost = 7,
				position = {
					x = -1.4,
					y = 6.4,
				},
			},
			{
				connections = {
					"b5",
				},
				isRoot = false,
				choiceGroup = "sangrado",
				half = "None",
				effects = {
					{
						type = "Contagion",
						value = 0.5,
					},
				},
				id = "bo2",
				displayName = "Contagio",
				description = "Elige 1. Al morir, un enemigo que sangra pasa la mitad de sus pilas a los que estén a 4 m.",
				cost = 7,
				position = {
					x = 0,
					y = 6.9,
				},
			},
			{
				connections = {
					"b5",
				},
				isRoot = false,
				choiceGroup = "sangrado",
				half = "None",
				effects = {
					{
						type = "BleedFeast",
						value = 3,
					},
				},
				id = "bo3",
				displayName = "Banquete",
				description = "Elige 1. Cada enemigo que muere sangrando te cura 3 de vida.",
				cost = 7,
				position = {
					x = 1.4,
					y = 6.4,
				},
			},
			{
				connections = {
					"core",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "MistBleedOnPass",
						value = 2,
					},
				},
				id = "e1",
				displayName = "Filo de niebla (E)",
				description = "Al atravesar a un enemigo, la niebla le deja 2 pilas de sangrado.",
				cost = 3,
				position = {
					x = 2.4,
					y = 1.7,
				},
			},
			{
				connections = {
					"e1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "MistSlow",
						value = 0.3,
					},
				},
				id = "e2",
				displayName = "Escarcha (E)",
				description = "Los enemigos que atraviesas se mueven un 30% más lento durante 2 s.",
				cost = 3,
				position = {
					x = 3.2,
					y = 3.3,
				},
			},
			{
				connections = {
					"e2",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "MistDuration",
						value = 1,
					},
				},
				id = "e3",
				displayName = "Niebla densa (E)",
				description = "La niebla dura 1 s más.",
				cost = 4,
				position = {
					x = 3.2,
					y = 4.9,
				},
			},
			{
				connections = {
					"e3",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "MistBleedOnPass",
						value = 2,
					},
				},
				id = "e5",
				displayName = "Filo de niebla II (E)",
				description = "Al atravesar a un enemigo, la niebla le deja 2 pilas de sangrado más.",
				cost = 6,
				position = {
					x = 3.2,
					y = 6.5,
				},
			},
			{
				connections = {
					"e1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "MistCooldown",
						value = 2,
					},
				},
				id = "e4",
				displayName = "Disipación (E)",
				description = "La niebla se recarga 2 s más rápido.",
				cost = 3,
				position = {
					x = 4.8,
					y = 2.5,
				},
			},
			{
				connections = {
					"e4",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "MistSlow",
						value = 0.15,
					},
				},
				id = "e6",
				displayName = "Escarcha II (E)",
				description = "Los enemigos que atraviesas se mueven un 15% más lento.",
				cost = 6,
				position = {
					x = 4.8,
					y = 4.1,
				},
			},
			{
				connections = {
					"e6",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "MistDuration",
						value = 1,
					},
				},
				id = "e7",
				displayName = "Niebla densa II (E)",
				description = "La niebla dura 1 s más.",
				cost = 7,
				position = {
					x = 4.8,
					y = 5.7,
				},
			},
			{
				connections = {
					"e6",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "MistCooldown",
						value = 2,
					},
				},
				id = "e8",
				displayName = "Disipación II (E)",
				description = "La niebla se recarga 2 s más rápido.",
				cost = 6,
				position = {
					x = 6.4,
					y = 4.9,
				},
			},
			{
				connections = {
					"e5",
				},
				isRoot = false,
				choiceGroup = "e",
				half = "None",
				effects = {
					{
						type = "MistTrail",
						value = 2,
					},
				},
				id = "eo1",
				displayName = "Estela sangrienta (E)",
				description = "Elige 1. La niebla deja manchas de sangre que duran 3 s: quien las pisa recibe 2 pilas por segundo.",
				cost = 7,
				position = {
					x = 2,
					y = 7.8,
				},
			},
			{
				connections = {
					"e5",
				},
				isRoot = false,
				choiceGroup = "e",
				half = "None",
				effects = {
					{
						type = "MistAmbush",
						value = 5,
					},
				},
				id = "eo2",
				displayName = "Emboscada (E)",
				description = "Elige 1. El primer disparo que acierta después de la niebla hace 5 veces el daño.",
				cost = 7,
				position = {
					x = 3.4,
					y = 8.3,
				},
			},
			{
				connections = {
					"e5",
				},
				isRoot = false,
				choiceGroup = "e",
				half = "None",
				effects = {
					{
						type = "MistBats",
						value = 3,
					},
				},
				id = "eo3",
				displayName = "Bandada (E)",
				description = "Elige 1. Al terminar la niebla, murciélagos en 4 m: 3 veces el daño de una bala, 3 pilas y aturden 1 s.",
				cost = 7,
				position = {
					x = 4.8,
					y = 7.6,
				},
			},
			{
				connections = {
					"core",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "UltDuration",
						value = 1.5,
					},
				},
				id = "f1",
				displayName = "Sangre prolongada (F)",
				description = "Río de sangre dura 1,5 s más.",
				cost = 4,
				position = {
					x = 3.5,
					y = 0,
				},
			},
			{
				connections = {
					"f1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "UltDuration",
						value = 2,
					},
				},
				id = "f4",
				displayName = "Sangre prolongada II (F)",
				description = "Río de sangre dura 2 s más.",
				cost = 6,
				position = {
					x = 5.2,
					y = 0.8,
				},
			},
			{
				connections = {
					"f1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "UltCooldown",
						value = 8,
					},
				},
				id = "f2",
				displayName = "Frenesí (F)",
				description = "Río de sangre se recarga 8 s más rápido.",
				cost = 5,
				position = {
					x = 5.2,
					y = -0.9,
				},
			},
			{
				connections = {
					"f4",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "UltLifeSteal",
						value = 0.15,
					},
				},
				id = "f3",
				displayName = "Sed eterna (F)",
				description = "+15 puntos de robo de vida durante Río de sangre.",
				cost = 6,
				position = {
					x = 6.8,
					y = 0.8,
				},
			},
			{
				connections = {
					"f2",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "UltCooldown",
						value = 8,
					},
				},
				id = "f5",
				displayName = "Frenesí II (F)",
				description = "Río de sangre se recarga 8 s más rápido.",
				cost = 8,
				position = {
					x = 6.8,
					y = -0.9,
				},
			},
			{
				connections = {
					"f3",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "UltLifeSteal",
						value = 0.15,
					},
				},
				id = "f6",
				displayName = "Sed eterna II (F)",
				description = "+15 puntos más de robo de vida durante Río de sangre.",
				cost = 8,
				position = {
					x = 8.4,
					y = 0.8,
				},
			},
			{
				connections = {
					"f6",
				},
				isRoot = false,
				choiceGroup = "f",
				half = "None",
				effects = {
					{
						type = "UltKillCooldown",
						value = 0.5,
					},
				},
				id = "fo1",
				displayName = "Sed insaciable (F)",
				description = "Elige 1. Cada enemigo que muere durante el río baja 0,5 s el enfriamiento de la F (hasta 10 s).",
				cost = 8,
				position = {
					x = 9.8,
					y = 2.2,
				},
			},
			{
				connections = {
					"f6",
				},
				isRoot = false,
				choiceGroup = "f",
				half = "None",
				effects = {
					{
						type = "UltRiverTide",
						value = 1.75,
					},
				},
				id = "fo2",
				displayName = "Marea roja (F)",
				description = "Elige 1. El río crece de 4 a 7 m y cada tick hace la mitad del daño de una bala a los que estén dentro.",
				cost = 8,
				position = {
					x = 10.2,
					y = 0.7,
				},
			},
			{
				connections = {
					"f6",
				},
				isRoot = false,
				choiceGroup = "f",
				half = "None",
				effects = {
					{
						type = "UltBleedHaste",
						value = 2,
					},
				},
				id = "fo3",
				displayName = "Pacto de sangre (F)",
				description = "Elige 1. Mientras dura el río, el sangrado de todos los enemigos hace tick el doble de rápido.",
				cost = 8,
				position = {
					x = 9.9,
					y = -0.8,
				},
			},
		},
		id = "alucard_tree",
	},
	frieren_tree = {
		_class = "SkillTreeDefinition",
		_asset = "Frieren_Tree.asset",
		nodes = {
			{
				connections = {
					"v1",
					"d1",
					"s1",
					"za1",
					"qi1",
					"mr1",
					"ep",
					"fp1",
				},
				isRoot = true,
				half = "None",
				effects = {
					{
						type = "DamagePercent",
						value = 0.05,
					},
				},
				id = "core",
				displayName = "Grimorio",
				description = "+5% de daño a todo.",
				cost = 1,
				position = {
					x = 0,
					y = 0,
				},
			},
			{
				connections = {
					"core",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "MaxHealth",
						value = 10,
					},
				},
				id = "v1",
				displayName = "Vitalidad I",
				description = "+10 de vida máxima.",
				cost = 1,
				position = {
					x = -1.5,
					y = -1.5,
				},
			},
			{
				connections = {
					"v1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "MaxHealth",
						value = 15,
					},
				},
				id = "v2",
				displayName = "Vitalidad II",
				description = "+15 de vida máxima.",
				cost = 2,
				position = {
					x = -2.5,
					y = -2.8,
				},
			},
			{
				connections = {
					"v2",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "MaxHealth",
						value = 20,
					},
				},
				id = "v3",
				displayName = "Vitalidad III",
				description = "+20 de vida máxima.",
				cost = 3,
				position = {
					x = -3.5,
					y = -4.1,
				},
			},
			{
				connections = {
					"core",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "DamagePercent",
						value = 0.03,
					},
				},
				id = "d1",
				displayName = "Poder arcano I",
				description = "+3% de daño a todo.",
				cost = 1,
				position = {
					x = 0,
					y = -1.5,
				},
			},
			{
				connections = {
					"d1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "DamagePercent",
						value = 0.03,
					},
				},
				id = "d2",
				displayName = "Poder arcano II",
				description = "+3% de daño a todo.",
				cost = 2,
				position = {
					x = 0,
					y = -3,
				},
			},
			{
				connections = {
					"d2",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "DamagePercent",
						value = 0.04,
					},
				},
				id = "d3",
				displayName = "Poder arcano III",
				description = "+4% de daño a todo.",
				cost = 4,
				position = {
					x = 0,
					y = -4.5,
				},
			},
			{
				connections = {
					"core",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "MoveSpeedPercent",
						value = 0.03,
					},
				},
				id = "s1",
				displayName = "Zancada I",
				description = "+3% de velocidad de movimiento.",
				cost = 1,
				position = {
					x = 1.5,
					y = -1.5,
				},
			},
			{
				connections = {
					"s1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "MoveSpeedPercent",
						value = 0.03,
					},
				},
				id = "s2",
				displayName = "Zancada II",
				description = "+3% de velocidad de movimiento.",
				cost = 2,
				position = {
					x = 2.5,
					y = -2.8,
				},
			},
			{
				connections = {
					"s2",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "MoveSpeedPercent",
						value = 0.04,
					},
				},
				id = "s3",
				displayName = "Zancada III",
				description = "+4% de velocidad de movimiento.",
				cost = 3,
				position = {
					x = 3.5,
					y = -4.1,
				},
			},
			{
				connections = {
					"core",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "ZoltraakDamagePercent",
						value = 0.15,
					},
				},
				id = "za1",
				displayName = "Zoltraak afinado I",
				description = "+15% de daño del Zoltraak (también el Eco, la Lluvia y la Explosión final).",
				cost = 2,
				position = {
					x = 0,
					y = 1.8,
				},
			},
			{
				connections = {
					"za1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "ZoltraakChargeTime",
						value = 0.15,
					},
				},
				id = "zc1",
				displayName = "Canalización rápida I",
				description = "La carga del Zoltraak tarda 0,15 s menos.",
				cost = 2,
				position = {
					x = -1.5,
					y = 3.3,
				},
			},
			{
				connections = {
					"zc1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "ZoltraakChargeTime",
						value = 0.15,
					},
				},
				id = "zc2",
				displayName = "Canalización rápida II",
				description = "La carga del Zoltraak tarda 0,15 s menos (1,2 → 0,9 s con las dos).",
				cost = 4,
				position = {
					x = -1.5,
					y = 4.8,
				},
			},
			{
				connections = {
					"za1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "ZoltraakDamagePercent",
						value = 0.15,
					},
				},
				id = "za2",
				displayName = "Zoltraak afinado II",
				description = "+15% de daño del Zoltraak.",
				cost = 4,
				position = {
					x = 0,
					y = 4.2,
				},
			},
			{
				connections = {
					"za1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "ZoltraakRadius",
						value = 0.5,
					},
				},
				id = "zr1",
				displayName = "Onda expansiva I",
				description = "+0,5 m de radio del Zoltraak.",
				cost = 3,
				position = {
					x = 1.5,
					y = 3.3,
				},
			},
			{
				connections = {
					"zr1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "ZoltraakRadius",
						value = 0.5,
					},
				},
				id = "zr2",
				displayName = "Onda expansiva II",
				description = "+0,5 m de radio del Zoltraak.",
				cost = 5,
				position = {
					x = 1.5,
					y = 4.8,
				},
			},
			{
				connections = {
					"za2",
				},
				isRoot = false,
				choiceGroup = "zoltraak",
				half = "None",
				effects = {
					{
						type = "ZoltraakOvercharge",
						value = 1,
					},
				},
				id = "zo1",
				displayName = "Sobrecarga",
				description = "Elige 1. Tras soltar un Zoltraak al 100%, el siguiente sale cargado al instante.",
				cost = 7,
				position = {
					x = -1.6,
					y = 6.5,
				},
			},
			{
				connections = {
					"za2",
				},
				isRoot = false,
				choiceGroup = "zoltraak",
				half = "None",
				effects = {
					{
						type = "ZoltraakEcho",
						value = 0.5,
					},
				},
				id = "zo2",
				displayName = "Eco",
				description = "Elige 1. A carga completa, 0,3 s después cae una segunda explosión con 50% del daño y 70% del radio.",
				cost = 7,
				position = {
					x = 0,
					y = 6.2,
				},
			},
			{
				connections = {
					"za2",
				},
				isRoot = false,
				choiceGroup = "zoltraak",
				half = "None",
				effects = {
					{
						type = "ZoltraakFrost",
						value = 0.4,
					},
				},
				id = "zo3",
				displayName = "Escarcha arcana",
				description = "Elige 1. A carga completa, ralentiza 40% durante 3 s a los enemigos golpeados.",
				cost = 7,
				position = {
					x = 1.6,
					y = 6.5,
				},
			},
			{
				connections = {
					"core",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "BeamDamagePercent",
						value = 0.15,
					},
				},
				id = "qi1",
				displayName = "Rayo intenso I",
				description = "+15% de daño del rayo de maná.",
				cost = 2,
				position = {
					x = -3,
					y = 1.6,
				},
			},
			{
				connections = {
					"qi1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "BeamRadius",
						value = 0.2,
					},
				},
				id = "qw",
				displayName = "Rayo ancho",
				description = "+0,2 m de grosor del rayo (0,4 → 0,6).",
				cost = 3,
				position = {
					x = -3,
					y = 3.3,
				},
			},
			{
				connections = {
					"qi1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "BeamDamagePercent",
						value = 0.15,
					},
				},
				id = "qi2",
				displayName = "Rayo intenso II",
				description = "+15% de daño del rayo de maná.",
				cost = 4,
				position = {
					x = -4.6,
					y = 3.4,
				},
			},
			{
				connections = {
					"qi1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "BeamCooldown",
						value = 0.25,
					},
				},
				id = "qc1",
				displayName = "Recarga arcana I",
				description = "El rayo enfría 0,25 s menos.",
				cost = 2,
				position = {
					x = -6,
					y = 3,
				},
			},
			{
				connections = {
					"qc1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "BeamCooldown",
						value = 0.25,
					},
				},
				id = "qc2",
				displayName = "Recarga arcana II",
				description = "El rayo enfría 0,25 s menos.",
				cost = 4,
				position = {
					x = -6,
					y = 4.6,
				},
			},
			{
				connections = {
					"qi2",
				},
				isRoot = false,
				choiceGroup = "rayo",
				half = "None",
				effects = {
					{
						type = "BeamExtraCharges",
						value = 1,
					},
				},
				id = "qo1",
				displayName = "Doble carga",
				description = "Elige 1. +1 carga: dos rayos seguidos; se recargan de una en una.",
				cost = 7,
				position = {
					x = -6,
					y = 6.2,
				},
			},
			{
				connections = {
					"qi2",
				},
				isRoot = false,
				choiceGroup = "rayo",
				half = "None",
				effects = {
					{
						type = "BeamFrost",
						value = 0.6,
					},
				},
				id = "qo2",
				displayName = "Rayo gélido",
				description = "Elige 1. Ralentiza 60% durante 3 s a cada enemigo que atraviesa.",
				cost = 7,
				position = {
					x = -4.6,
					y = 5.6,
				},
			},
			{
				connections = {
					"qi2",
				},
				isRoot = false,
				choiceGroup = "rayo",
				half = "None",
				effects = {
					{
						type = "BeamPierceDamage",
						value = 0.15,
					},
				},
				id = "qo3",
				displayName = "Perforación creciente",
				description = "Elige 1. +15% de daño por cada enemigo ya atravesado (hasta +90%).",
				cost = 7,
				position = {
					x = -3.2,
					y = 6.2,
				},
			},
			{
				connections = {
					"core",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "ManaMax",
						value = 20,
					},
				},
				id = "mr1",
				displayName = "Reserva I",
				description = "+20 de maná máximo.",
				cost = 2,
				position = {
					x = -3,
					y = 0,
				},
			},
			{
				connections = {
					"mr1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "ManaMax",
						value = 20,
					},
				},
				id = "mr2",
				displayName = "Reserva II",
				description = "+20 de maná máximo.",
				cost = 4,
				position = {
					x = -4.6,
					y = -1,
				},
			},
			{
				connections = {
					"mr1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "ManaRegen",
						value = 0.75,
					},
				},
				id = "mf1",
				displayName = "Flujo I",
				description = "+0,75 de maná por segundo.",
				cost = 2,
				position = {
					x = -4.6,
					y = 0.6,
				},
			},
			{
				connections = {
					"mf1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "ManaRegen",
						value = 0.75,
					},
				},
				id = "mf2",
				displayName = "Flujo II",
				description = "+0,75 de maná por segundo.",
				cost = 4,
				position = {
					x = -6.2,
					y = 1,
				},
			},
			{
				connections = {
					"mf2",
				},
				isRoot = false,
				choiceGroup = "mana",
				half = "None",
				effects = {
					{
						type = "ManaCostPercent",
						value = 0.4,
					},
				},
				id = "mo1",
				displayName = "Eficiencia",
				description = "Elige 1. La Q, la E y la F cuestan 40% menos maná.",
				cost = 7,
				position = {
					x = -7.6,
					y = 2.4,
				},
			},
			{
				connections = {
					"mf2",
				},
				isRoot = false,
				choiceGroup = "mana",
				half = "None",
				effects = {
					{
						type = "ManaOnKill",
						value = 3,
					},
				},
				id = "mo2",
				displayName = "Absorción",
				description = "Elige 1. +3 de maná por cada enemigo que muere.",
				cost = 7,
				position = {
					x = -8,
					y = 0.9,
				},
			},
			{
				connections = {
					"mf2",
				},
				isRoot = false,
				choiceGroup = "mana",
				half = "None",
				effects = {
					{
						type = "ManaFocus",
						value = 2,
					},
				},
				id = "mo3",
				displayName = "Concentración",
				description = "Elige 1. Regeneras el doble de maná si no recibiste daño en 3 s.",
				cost = 7,
				position = {
					x = -7.6,
					y = -0.6,
				},
			},
			{
				connections = {
					"core",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "FieldRadius",
						value = 1,
					},
				},
				id = "ep",
				displayName = "Pradera",
				description = "+1 m de radio del campo de flores.",
				cost = 2,
				position = {
					x = 3,
					y = 1.6,
				},
			},
			{
				connections = {
					"ep",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "FieldPoison",
						value = 0.5,
					},
				},
				id = "ev1",
				displayName = "Flores venenosas",
				description = "El campo envenena: cada segundo, la mitad del daño del disparo básico; sigue 3 s después de salir.",
				cost = 5,
				position = {
					x = 3,
					y = 3.3,
				},
			},
			{
				connections = {
					"ev1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "FieldPoisonDamagePercent",
						value = 0.5,
					},
				},
				id = "ev2",
				displayName = "Veneno II",
				description = "+50% de daño del veneno.",
				cost = 6,
				position = {
					x = 3,
					y = 4.9,
				},
			},
			{
				connections = {
					"ep",
				},
				isRoot = false,
				choiceGroup = "flor1",
				half = "Left",
				effects = {
					{
						type = "FieldHeal",
						value = 0.01,
					},
				},
				id = "es1c",
				displayName = "Cura I",
				description = "Elige una mitad. El campo cura +1% de tu vida máxima por segundo.",
				cost = 2,
				position = {
					x = 4.5,
					y = 3.4,
				},
			},
			{
				connections = {
					"ep",
				},
				isRoot = false,
				choiceGroup = "flor1",
				half = "Right",
				effects = {
					{
						type = "FieldSlow",
						value = 0.1,
					},
				},
				id = "es1r",
				displayName = "Freno I",
				description = "Elige una mitad. El campo ralentiza 10 puntos más (máximo 80%).",
				cost = 2,
				position = {
					x = 4.5,
					y = 3.4,
				},
			},
			{
				connections = {
					"es1c",
					"es1r",
				},
				isRoot = false,
				choiceGroup = "flor2",
				half = "Left",
				effects = {
					{
						type = "FieldHeal",
						value = 0.01,
					},
				},
				id = "es2c",
				displayName = "Cura II",
				description = "Elige una mitad. El campo cura +1% de tu vida máxima por segundo.",
				cost = 3,
				position = {
					x = 4.5,
					y = 4.9,
				},
			},
			{
				connections = {
					"es1c",
					"es1r",
				},
				isRoot = false,
				choiceGroup = "flor2",
				half = "Right",
				effects = {
					{
						type = "FieldSlow",
						value = 0.1,
					},
				},
				id = "es2r",
				displayName = "Freno II",
				description = "Elige una mitad. El campo ralentiza 10 puntos más (máximo 80%).",
				cost = 3,
				position = {
					x = 4.5,
					y = 4.9,
				},
			},
			{
				connections = {
					"es2c",
					"es2r",
				},
				isRoot = false,
				choiceGroup = "flor3",
				half = "Left",
				effects = {
					{
						type = "FieldHeal",
						value = 0.01,
					},
				},
				id = "es3c",
				displayName = "Cura III",
				description = "Elige una mitad. El campo cura +1% de tu vida máxima por segundo.",
				cost = 4,
				position = {
					x = 4.5,
					y = 6.4,
				},
			},
			{
				connections = {
					"es2c",
					"es2r",
				},
				isRoot = false,
				choiceGroup = "flor3",
				half = "Right",
				effects = {
					{
						type = "FieldSlow",
						value = 0.1,
					},
				},
				id = "es3r",
				displayName = "Freno III",
				description = "Elige una mitad. El campo ralentiza 10 puntos más (máximo 80%).",
				cost = 4,
				position = {
					x = 4.5,
					y = 6.4,
				},
			},
			{
				connections = {
					"es3c",
					"es3r",
				},
				isRoot = false,
				choiceGroup = "flor4",
				half = "Left",
				effects = {
					{
						type = "FieldHeal",
						value = 0.01,
					},
				},
				id = "es4c",
				displayName = "Cura IV",
				description = "Elige una mitad. El campo cura +1% de tu vida máxima por segundo.",
				cost = 5,
				position = {
					x = 4.5,
					y = 7.9,
				},
			},
			{
				connections = {
					"es3c",
					"es3r",
				},
				isRoot = false,
				choiceGroup = "flor4",
				half = "Right",
				effects = {
					{
						type = "FieldSlow",
						value = 0.1,
					},
				},
				id = "es4r",
				displayName = "Freno IV",
				description = "Elige una mitad. El campo ralentiza 10 puntos más (máximo 80%).",
				cost = 5,
				position = {
					x = 4.5,
					y = 7.9,
				},
			},
			{
				connections = {
					"ep",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "FieldDuration",
						value = 1.5,
					},
				},
				id = "ef",
				displayName = "Floración larga",
				description = "El campo dura 1,5 s más.",
				cost = 3,
				position = {
					x = 6,
					y = 3.2,
				},
			},
			{
				connections = {
					"ef",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "FieldCooldown",
						value = 3,
					},
				},
				id = "eb",
				displayName = "Brote rápido",
				description = "El campo enfría 3 s menos.",
				cost = 3,
				position = {
					x = 6.1,
					y = 4.8,
				},
			},
			{
				connections = {
					"core",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "PulseDuration",
						value = 1.5,
					},
				},
				id = "fp1",
				displayName = "Pulso prolongado I",
				description = "El pulso dura 1,5 s más.",
				cost = 3,
				position = {
					x = 3,
					y = 0,
				},
			},
			{
				connections = {
					"fp1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "PulseStun",
						value = 0.5,
					},
				},
				id = "ft",
				displayName = "Terror",
				description = "El pulso aturde 0,5 s más.",
				cost = 4,
				position = {
					x = 4.6,
					y = 1.4,
				},
			},
			{
				connections = {
					"fp1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "PulseDuration",
						value = 1.5,
					},
				},
				id = "fp2",
				displayName = "Pulso prolongado II",
				description = "El pulso dura 1,5 s más.",
				cost = 5,
				position = {
					x = 4.8,
					y = -0.2,
				},
			},
			{
				connections = {
					"fp1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "PulseCooldown",
						value = 8,
					},
				},
				id = "fr1",
				displayName = "Recuperación I",
				description = "El pulso enfría 8 s menos.",
				cost = 4,
				position = {
					x = 4.4,
					y = -1.9,
				},
			},
			{
				connections = {
					"fr1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "PulseCooldown",
						value = 8,
					},
				},
				id = "fr2",
				displayName = "Recuperación II",
				description = "El pulso enfría 8 s menos.",
				cost = 6,
				position = {
					x = 5.6,
					y = -3.3,
				},
			},
			{
				connections = {
					"fp2",
				},
				isRoot = false,
				choiceGroup = "pulso",
				half = "None",
				effects = {
					{
						type = "PulseWholeMap",
						value = 1,
					},
				},
				id = "fo1",
				displayName = "Dominio",
				description = "Elige 1. El pulso aturde y ralentiza a todos los enemigos del mapa.",
				cost = 8,
				position = {
					x = 7.2,
					y = 1.8,
				},
			},
			{
				connections = {
					"fp2",
				},
				isRoot = false,
				choiceGroup = "pulso",
				half = "None",
				effects = {
					{
						type = "PulseZoltraakRain",
						value = 1,
					},
				},
				id = "fo2",
				displayName = "Lluvia de Zoltraak",
				description = "Elige 1. Mientras dura, cada 1 s cae del cielo un Zoltraak completo sobre un enemigo al azar del radio.",
				cost = 8,
				position = {
					x = 7.6,
					y = 0.4,
				},
			},
			{
				connections = {
					"fp2",
				},
				isRoot = false,
				choiceGroup = "pulso",
				half = "None",
				effects = {
					{
						type = "PulseFinalBlast",
						value = 3,
					},
				},
				id = "fo3",
				displayName = "Explosión final",
				description = "Elige 1. Al terminar, todos los enemigos del radio reciben el daño de 3 Zoltraak completos.",
				cost = 8,
				position = {
					x = 7.6,
					y = -1.1,
				},
			},
			{
				connections = {
					"fp2",
				},
				isRoot = false,
				choiceGroup = "pulso",
				half = "None",
				effects = {
					{
						type = "PulseMark",
						value = 0.3,
					},
				},
				id = "fo4",
				displayName = "Marca de maná",
				description = "Elige 1. Los enemigos tocados por el pulso reciben +30% de daño de todo mientras dure.",
				cost = 8,
				position = {
					x = 7.2,
					y = -2.5,
				},
			},
		},
		id = "frieren_tree",
	},
	guts_tree = {
		_class = "SkillTreeDefinition",
		_asset = "Guts_Tree.asset",
		nodes = {
			{
				connections = {
					"v1",
					"d1",
					"s1",
					"k1",
					"q1",
					"i1",
					"e1",
					"f1",
				},
				isRoot = true,
				half = "None",
				effects = {
					{
						type = "DamagePercent",
						value = 0.05,
					},
				},
				id = "core",
				displayName = "Dragonslayer",
				description = "Tu Dragonslayer: +5% de daño.",
				cost = 1,
				position = {
					x = 0,
					y = 0,
				},
			},
			{
				connections = {
					"core",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "MaxHealth",
						value = 10,
					},
				},
				id = "v1",
				displayName = "Vitalidad I",
				description = "+10 de vida máxima.",
				cost = 1,
				position = {
					x = -1.6,
					y = -1.5,
				},
			},
			{
				connections = {
					"v1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "MaxHealth",
						value = 15,
					},
				},
				id = "v2",
				displayName = "Vitalidad II",
				description = "+15 de vida máxima.",
				cost = 2,
				position = {
					x = -2.8,
					y = -2.9,
				},
			},
			{
				connections = {
					"v2",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "MaxHealth",
						value = 20,
					},
				},
				id = "v3",
				displayName = "Vitalidad III",
				description = "+20 de vida máxima.",
				cost = 3,
				position = {
					x = -4,
					y = -4.3,
				},
			},
			{
				connections = {
					"v3",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "MaxHealth",
						value = 25,
					},
				},
				id = "v4",
				displayName = "Vitalidad IV",
				description = "+25 de vida máxima.",
				cost = 4,
				position = {
					x = -5.2,
					y = -5.7,
				},
			},
			{
				connections = {
					"v4",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "LastStand",
						value = 0.25,
					},
				},
				id = "v5",
				displayName = "Lucha sin fin",
				description = "Con menos del 30% de vida recibes un 25% menos de daño.",
				cost = 10,
				position = {
					x = -6.4,
					y = -7.1,
				},
			},
			{
				connections = {
					"core",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "DamagePercent",
						value = 0.03,
					},
				},
				id = "d1",
				displayName = "Filo I",
				description = "+3% de daño.",
				cost = 1,
				position = {
					x = 0,
					y = -1.6,
				},
			},
			{
				connections = {
					"d1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "DamagePercent",
						value = 0.03,
					},
				},
				id = "d2",
				displayName = "Filo II",
				description = "+3% de daño.",
				cost = 2,
				position = {
					x = -0.75,
					y = -3.1,
				},
			},
			{
				connections = {
					"d1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "DamagePercent",
						value = 0.04,
					},
				},
				id = "d3",
				displayName = "Filo III",
				description = "+4% de daño.",
				cost = 6,
				position = {
					x = 0.75,
					y = -3.1,
				},
			},
			{
				connections = {
					"core",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "MoveSpeedPercent",
						value = 0.03,
					},
				},
				id = "s1",
				displayName = "Zancada I",
				description = "+3% de velocidad.",
				cost = 1,
				position = {
					x = 1.6,
					y = -1.5,
				},
			},
			{
				connections = {
					"s1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "MoveSpeedPercent",
						value = 0.03,
					},
				},
				id = "s2",
				displayName = "Zancada II",
				description = "+3% de velocidad.",
				cost = 2,
				position = {
					x = 2.8,
					y = -2.9,
				},
			},
			{
				connections = {
					"s2",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "MoveSpeedPercent",
						value = 0.04,
					},
				},
				id = "s3",
				displayName = "Zancada III",
				description = "+4% de velocidad.",
				cost = 3,
				position = {
					x = 4,
					y = -4.3,
				},
			},
			{
				connections = {
					"v2",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "SoulHealBonus",
						value = 0.01,
					},
				},
				id = "a1",
				displayName = "Alma voraz",
				description = "Las almas curan 1 punto de porcentaje más (2% a 3% de tu vida).",
				cost = 4,
				position = {
					x = -1.9,
					y = -4.6,
				},
			},
			{
				connections = {
					"a1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "SoulHealBonus",
						value = 0.01,
					},
				},
				id = "a2",
				displayName = "Alma voraz II",
				description = "Las almas curan otro punto de porcentaje más (3% a 4%).",
				cost = 6,
				position = {
					x = -1.9,
					y = -6.1,
				},
			},
			{
				connections = {
					"a1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "SoulPickupRadius",
						value = 1,
					},
				},
				id = "a3",
				displayName = "Imán",
				description = "Recoges las almas desde 1 m más lejos (1,5 a 2,5 m).",
				cost = 3,
				position = {
					x = -3.4,
					y = -5.9,
				},
			},
			{
				connections = {
					"a3",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "SoulLifetime",
						value = 5,
					},
				},
				id = "a4",
				displayName = "Almas duraderas",
				description = "Las almas duran 5 s más en el piso (10 a 15 s).",
				cost = 4,
				position = {
					x = -4.4,
					y = -7,
				},
			},
			{
				connections = {
					"a2",
				},
				isRoot = false,
				choiceGroup = "almas",
				half = "None",
				effects = {
					{
						type = "SoulFury",
						value = 10,
					},
				},
				id = "ao1",
				displayName = "Almas de furia",
				description = "Elige 1. Cada alma que recoges te da 10 de Furia.",
				cost = 6,
				position = {
					x = -2.8,
					y = -7.7,
				},
			},
			{
				connections = {
					"a2",
				},
				isRoot = false,
				choiceGroup = "almas",
				half = "None",
				effects = {
					{
						type = "SoulBurst",
						value = 1,
					},
				},
				id = "ao2",
				displayName = "Estallido",
				description = "Elige 1. Al recoger un alma, explota y hace el daño de un golpe de espada a los enemigos a 3 m.",
				cost = 6,
				position = {
					x = -1.6,
					y = -8.6,
				},
			},
			{
				connections = {
					"a2",
				},
				isRoot = false,
				choiceGroup = "almas",
				half = "None",
				effects = {
					{
						type = "SoulMagnet",
						value = 6,
					},
				},
				id = "ao3",
				displayName = "Almas errantes",
				description = "Elige 1. Las almas que están a 6 m o menos vuelan solas hacia ti.",
				cost = 6,
				position = {
					x = -0.5,
					y = -7.5,
				},
			},
			{
				connections = {
					"s2",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "FuryGainPercent",
						value = 0.25,
					},
				},
				id = "r1",
				displayName = "Rabia",
				description = "+25% de Furia por golpe.",
				cost = 4,
				position = {
					x = 1.9,
					y = -4.6,
				},
			},
			{
				connections = {
					"r1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "FuryGainPercent",
						value = 0.25,
					},
				},
				id = "r2",
				displayName = "Rabia II",
				description = "+25% más de Furia por golpe.",
				cost = 6,
				position = {
					x = 1.9,
					y = -6.1,
				},
			},
			{
				connections = {
					"r1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "FuryGainPercent",
						value = 0.25,
					},
				},
				id = "r3",
				displayName = "Rabia III",
				description = "+25% más de Furia por golpe.",
				cost = 6,
				position = {
					x = 3.4,
					y = -5.9,
				},
			},
			{
				connections = {
					"r2",
				},
				isRoot = false,
				choiceGroup = "furia",
				half = "None",
				effects = {
					{
						type = "FuryEmpower",
						value = 3,
					},
				},
				id = "ro1",
				displayName = "Ira contenida",
				description = "Elige 1. La Furia llena hace el triple de daño en vez del doble (espada, Q y E).",
				cost = 7,
				position = {
					x = 1,
					y = -7.5,
				},
			},
			{
				connections = {
					"r2",
				},
				isRoot = false,
				choiceGroup = "furia",
				half = "None",
				effects = {
					{
						type = "FuryUnleashed",
						value = 1.5,
					},
				},
				id = "ro2",
				displayName = "Furia desatada",
				description = "Elige 1. El golpe de espada con la Furia llena es de 360° y llega un 50% más lejos.",
				cost = 7,
				position = {
					x = 2.2,
					y = -8.5,
				},
			},
			{
				connections = {
					"r2",
				},
				isRoot = false,
				choiceGroup = "furia",
				half = "None",
				effects = {
					{
						type = "FuryEcho",
						value = 30,
					},
				},
				id = "ro3",
				displayName = "Eco de furia",
				description = "Elige 1. Al gastar la Furia llena, la barra vuelve a 30.",
				cost = 7,
				position = {
					x = 3.4,
					y = -7.6,
				},
			},
			{
				connections = {
					"core",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "FireRatePercent",
						value = 0.06,
					},
				},
				id = "k1",
				displayName = "Golpe ligero I",
				description = "+6% de cadencia de la espada.",
				cost = 2,
				position = {
					x = -3.4,
					y = 0,
				},
			},
			{
				connections = {
					"k1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "FireRatePercent",
						value = 0.06,
					},
				},
				id = "k2",
				displayName = "Golpe ligero II",
				description = "+6% de cadencia de la espada.",
				cost = 4,
				position = {
					x = -5,
					y = 0.8,
				},
			},
			{
				connections = {
					"k1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "SwordArc",
						value = 20,
					},
				},
				id = "k3",
				displayName = "Tajo amplio",
				description = "El golpe de espada abarca 20° más (120° a 140°).",
				cost = 3,
				position = {
					x = -5,
					y = -0.9,
				},
			},
			{
				connections = {
					"k2",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "SwordRange",
						value = 0.5,
					},
				},
				id = "k4",
				displayName = "Hoja larga",
				description = "La espada llega 0,5 m más lejos (3 a 3,5 m).",
				cost = 3,
				position = {
					x = -6.6,
					y = 0.8,
				},
			},
			{
				connections = {
					"k4",
				},
				isRoot = false,
				choiceGroup = "espada",
				half = "None",
				effects = {
					{
						type = "SwordWhirl",
						value = 4,
					},
				},
				id = "ko1",
				displayName = "Remolino",
				description = "Elige 1. Cada 4.º golpe de espada es un giro de 360°.",
				cost = 7,
				position = {
					x = -8,
					y = 2,
				},
			},
			{
				connections = {
					"k4",
				},
				isRoot = false,
				choiceGroup = "espada",
				half = "None",
				effects = {
					{
						type = "SwordHeavy",
						value = 0.5,
					},
				},
				id = "ko2",
				displayName = "Dragonslayer pesado",
				description = "Elige 1. La espada hace un 50% más de daño y empuja 1,5 m, pero golpea un 20% más lento.",
				cost = 7,
				position = {
					x = -8.3,
					y = 0.4,
				},
			},
			{
				connections = {
					"k4",
				},
				isRoot = false,
				choiceGroup = "espada",
				half = "None",
				effects = {
					{
						type = "SwordMomentum",
						value = 0.05,
					},
				},
				id = "ko3",
				displayName = "Impulso",
				description = "Elige 1. Cada enemigo golpeado suma +5% de daño a tus golpes siguientes (hasta +50%). Se pierde si fallas o pasan 3 s sin golpear.",
				cost = 7,
				position = {
					x = -7.8,
					y = -1.1,
				},
			},
			{
				connections = {
					"core",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "FlameBurnSeconds",
						value = 2,
					},
				},
				id = "q1",
				displayName = "Brasas (Q)",
				description = "La llamarada quema 2 s más.",
				cost = 3,
				position = {
					x = -2.4,
					y = 1.6,
				},
			},
			{
				connections = {
					"q1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "FlameBurnDamagePercent",
						value = 0.5,
					},
				},
				id = "q3",
				displayName = "Infierno (Q)",
				description = "La quemadura hace 50% más de daño.",
				cost = 5,
				position = {
					x = -3.2,
					y = 3.1,
				},
			},
			{
				connections = {
					"q3",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "FlameBurnSeconds",
						value = 2,
					},
				},
				id = "q5",
				displayName = "Brasas II (Q)",
				description = "La llamarada quema 2 s más.",
				cost = 6,
				position = {
					x = -3.2,
					y = 4.6,
				},
			},
			{
				connections = {
					"q5",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "FlameBurnDamagePercent",
						value = 0.5,
					},
				},
				id = "q6",
				displayName = "Infierno II (Q)",
				description = "La quemadura hace otro 50% más de daño.",
				cost = 8,
				position = {
					x = -3.2,
					y = 6.1,
				},
			},
			{
				connections = {
					"q1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "FlameCone",
						value = 30,
					},
				},
				id = "q2",
				displayName = "Llama ancha (Q)",
				description = "El cono de la llamarada es 30° más ancho.",
				cost = 3,
				position = {
					x = -4.8,
					y = 2.4,
				},
			},
			{
				connections = {
					"q2",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "FlameRange",
						value = 2,
					},
				},
				id = "q4",
				displayName = "Llama larga (Q)",
				description = "La llamarada llega 2 m más lejos.",
				cost = 4,
				position = {
					x = -4.8,
					y = 3.9,
				},
			},
			{
				connections = {
					"q6",
				},
				isRoot = false,
				choiceGroup = "q",
				half = "None",
				effects = {
					{
						type = "FlameGround",
						value = 3,
					},
				},
				id = "qo1",
				displayName = "Suelo ardiente (Q)",
				description = "Elige 1. La llamarada deja el piso en llamas 3 s: quema a los enemigos que lo pisan.",
				cost = 8,
				position = {
					x = -4.8,
					y = 7,
				},
			},
			{
				connections = {
					"q6",
				},
				isRoot = false,
				choiceGroup = "q",
				half = "None",
				effects = {
					{
						type = "FlameSpread",
						value = 3,
					},
				},
				id = "qo2",
				displayName = "Propagación (Q)",
				description = "Elige 1. Cuando muere un enemigo quemado, su quemadura pasa a los enemigos a 3 m.",
				cost = 8,
				position = {
					x = -3.5,
					y = 7.9,
				},
			},
			{
				connections = {
					"q6",
				},
				isRoot = false,
				choiceGroup = "q",
				half = "None",
				effects = {
					{
						type = "FlameExtraCharges",
						value = 1,
					},
				},
				id = "qo3",
				displayName = "Doble llamarada (Q)",
				description = "Elige 1. La llamarada tiene 2 cargas (se recargan de una en una).",
				cost = 8,
				position = {
					x = -2.1,
					y = 7.5,
				},
			},
			{
				connections = {
					"core",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "StunChance",
						value = 0.03,
					},
				},
				id = "i1",
				displayName = "Impacto I",
				description = "+3% de probabilidad de aturdir con la espada.",
				cost = 2,
				position = {
					x = 0,
					y = 1.8,
				},
			},
			{
				connections = {
					"i1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "StunChance",
						value = 0.03,
					},
				},
				id = "i2",
				displayName = "Impacto II",
				description = "+3% de probabilidad de aturdir con la espada.",
				cost = 3,
				position = {
					x = 0,
					y = 3.3,
				},
			},
			{
				connections = {
					"i2",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "StunChance",
						value = 0.03,
					},
				},
				id = "i3",
				displayName = "Impacto III",
				description = "+3% de probabilidad de aturdir con la espada.",
				cost = 4,
				position = {
					x = 0,
					y = 4.8,
				},
			},
			{
				connections = {
					"i3",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "StunChance",
						value = 0.03,
					},
				},
				id = "i4",
				displayName = "Impacto IV",
				description = "+3% de probabilidad de aturdir con la espada.",
				cost = 5,
				position = {
					x = 0,
					y = 6.3,
				},
			},
			{
				connections = {
					"i4",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "StunChance",
						value = 0.03,
					},
				},
				id = "i5",
				displayName = "Impacto V",
				description = "+3% de probabilidad de aturdir con la espada.",
				cost = 6,
				position = {
					x = 0,
					y = 7.8,
				},
			},
			{
				connections = {
					"i2",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "StunnedDamagePercent",
						value = 0.15,
					},
				},
				id = "ve1",
				displayName = "Verdugo",
				description = "+15% de daño a los enemigos aturdidos.",
				cost = 5,
				position = {
					x = -1.5,
					y = 3.6,
				},
			},
			{
				connections = {
					"ve1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "StunnedDamagePercent",
						value = 0.15,
					},
				},
				id = "ve2",
				displayName = "Verdugo II",
				description = "+15% más de daño a los enemigos aturdidos.",
				cost = 7,
				position = {
					x = -1.5,
					y = 5.1,
				},
			},
			{
				connections = {
					"i5",
				},
				isRoot = false,
				choiceGroup = "impacto",
				half = "None",
				effects = {
					{
						type = "StunSpread",
						value = 2,
					},
				},
				id = "io1",
				displayName = "Conmoción",
				description = "Elige 1. Cuando la espada aturde a un enemigo, el aturdimiento salta al enemigo más cercano a 2 m.",
				cost = 8,
				position = {
					x = -1.4,
					y = 9,
				},
			},
			{
				connections = {
					"i5",
				},
				isRoot = false,
				choiceGroup = "impacto",
				half = "None",
				effects = {
					{
						type = "StunExecute",
						value = 0.25,
					},
				},
				id = "io2",
				displayName = "Ejecutor",
				description = "Elige 1. Un golpe de espada mata al instante a un enemigo aturdido con menos del 25% de vida (no a los jefes).",
				cost = 8,
				position = {
					x = 0,
					y = 9.5,
				},
			},
			{
				connections = {
					"i5",
				},
				isRoot = false,
				choiceGroup = "impacto",
				half = "None",
				effects = {
					{
						type = "StunDuration",
						value = 1,
					},
				},
				id = "io3",
				displayName = "Golpe sordo",
				description = "Elige 1. El aturdimiento de la espada dura 1 s más (1,5 a 2,5 s).",
				cost = 8,
				position = {
					x = 1.4,
					y = 9,
				},
			},
			{
				connections = {
					"core",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "DashExtraCharges",
						value = 1,
					},
				},
				id = "e1",
				displayName = "Doble carga (E)",
				description = "La Embestida tiene 2 cargas (se recargan de una en una).",
				cost = 4,
				position = {
					x = 2.4,
					y = 1.7,
				},
			},
			{
				connections = {
					"e1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "DashExtraShots",
						value = 1,
					},
				},
				id = "e2",
				displayName = "Disparo doble (E)",
				description = "Después del dash dispara 2 veces, cada disparo a un enemigo distinto.",
				cost = 5,
				position = {
					x = 3.2,
					y = 3.3,
				},
			},
			{
				connections = {
					"e2",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "DashShotDamagePercent",
						value = 0.2,
					},
				},
				id = "e3",
				displayName = "Cañón pesado (E)",
				description = "Los disparos de la Embestida hacen un 20% más de daño.",
				cost = 8,
				position = {
					x = 3.2,
					y = 4.9,
				},
			},
			{
				connections = {
					"e1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "DashDistance",
						value = 1.5,
					},
				},
				id = "e4",
				displayName = "Dash largo (E)",
				description = "El dash recorre 1,5 m más.",
				cost = 3,
				position = {
					x = 4.8,
					y = 2.5,
				},
			},
			{
				connections = {
					"e4",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "DashCooldown",
						value = 1,
					},
				},
				id = "e5",
				displayName = "Recarga veloz (E)",
				description = "La Embestida se recarga 1 s antes.",
				cost = 3,
				position = {
					x = 4.8,
					y = 4.1,
				},
			},
			{
				connections = {
					"e5",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "DashCooldown",
						value = 1,
					},
				},
				id = "e6",
				displayName = "Recarga veloz II (E)",
				description = "La Embestida se recarga otro segundo antes.",
				cost = 6,
				position = {
					x = 4.8,
					y = 5.7,
				},
			},
			{
				connections = {
					"e3",
				},
				isRoot = false,
				choiceGroup = "e",
				half = "None",
				effects = {
					{
						type = "DashExplosive",
						value = 0.6,
					},
				},
				id = "eo1",
				displayName = "Cañón explosivo (E)",
				description = "Elige 1. Cada disparo explota y hace el 60% de su daño a los enemigos a 2,5 m.",
				cost = 8,
				position = {
					x = 2,
					y = 6.6,
				},
			},
			{
				connections = {
					"e3",
				},
				isRoot = false,
				choiceGroup = "e",
				half = "None",
				effects = {
					{
						type = "DashHunter",
						value = 0.25,
					},
				},
				id = "eo2",
				displayName = "Cazador (E)",
				description = "Elige 1. Si los disparos de la Embestida matan a alguien, la recarga de una carga avanza un 25% (una vez por lanzamiento).",
				cost = 8,
				position = {
					x = 3.3,
					y = 7.3,
				},
			},
			{
				connections = {
					"e3",
				},
				isRoot = false,
				choiceGroup = "e",
				half = "None",
				effects = {
					{
						type = "DashPierce",
						value = 0.2,
					},
				},
				id = "eo3",
				displayName = "Perforante (E)",
				description = "Elige 1. El disparo atraviesa a todos los enemigos en línea; cada uno recibe un 20% menos que el anterior (mínimo 40%).",
				cost = 8,
				position = {
					x = 4.8,
					y = 7.4,
				},
			},
			{
				connections = {
					"core",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "RoarStun",
						value = 1,
					},
					{
						type = "RoarRadius",
						value = 1.5,
					},
				},
				id = "f1",
				displayName = "Rugido (F)",
				description = "El rugido aturde 1 s más y llega 1,5 m más lejos.",
				cost = 4,
				position = {
					x = 3.5,
					y = 0,
				},
			},
			{
				connections = {
					"f1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "BerserkDamage",
						value = 0.1,
					},
				},
				id = "f2",
				displayName = "Ira (F)",
				description = "La armadura da +10 puntos de daño (x1,4 a x1,5 en el rango 1).",
				cost = 5,
				position = {
					x = 5.2,
					y = 0.8,
				},
			},
			{
				connections = {
					"f1",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "BerserkDamageTaken",
						value = 0.1,
					},
				},
				id = "f3",
				displayName = "Piel de hierro (F)",
				description = "Con la armadura recibes 10 puntos menos de daño (x0,5 a x0,4).",
				cost = 6,
				position = {
					x = 5.2,
					y = -0.9,
				},
			},
			{
				connections = {
					"f2",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "RoarStun",
						value = 1,
					},
					{
						type = "RoarRadius",
						value = 1.5,
					},
				},
				id = "f4",
				displayName = "Rugido II (F)",
				description = "El rugido aturde otro segundo más y llega 1,5 m más lejos.",
				cost = 6,
				position = {
					x = 6.8,
					y = 0.8,
				},
			},
			{
				connections = {
					"f4",
				},
				isRoot = false,
				half = "None",
				effects = {
					{
						type = "BerserkDamage",
						value = 0.1,
					},
				},
				id = "f5",
				displayName = "Ira II (F)",
				description = "La armadura da otros +10 puntos de daño.",
				cost = 8,
				position = {
					x = 8.4,
					y = 0.8,
				},
			},
			{
				connections = {
					"f5",
				},
				isRoot = false,
				choiceGroup = "f",
				half = "None",
				effects = {
					{
						type = "BerserkLowLife",
						value = 0.5,
					},
				},
				id = "fo1",
				displayName = "Bestia sin freno (F)",
				description = "Elige 1. Con la armadura puesta, cuanta menos vida tienes más daño haces: hasta +50% con el 10% de vida.",
				cost = 8,
				position = {
					x = 9.8,
					y = 2.2,
				},
			},
			{
				connections = {
					"f5",
				},
				isRoot = false,
				choiceGroup = "f",
				half = "None",
				effects = {
					{
						type = "BerserkSoulHeal",
						value = 2,
					},
				},
				id = "fo2",
				displayName = "Devorador (F)",
				description = "Elige 1. Con la armadura puesta, las almas curan el doble.",
				cost = 8,
				position = {
					x = 10.2,
					y = 0.7,
				},
			},
			{
				connections = {
					"f5",
				},
				isRoot = false,
				choiceGroup = "f",
				half = "None",
				effects = {
					{
						type = "BerserkFinalRoar",
						value = 3,
					},
				},
				id = "fo3",
				displayName = "Rugido final (F)",
				description = "Elige 1. Al quitarte la armadura sueltas un rugido en 6 m que hace el daño de 3 golpes de espada y aturde.",
				cost = 8,
				position = {
					x = 9.9,
					y = -0.8,
				},
			},
		},
		id = "guts_tree",
	},
}
