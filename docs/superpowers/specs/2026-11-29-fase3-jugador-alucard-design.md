# Fase 3: jugador y Alucard (diseño)

**Fecha:** 2026-11-29 · **Estado:** propuesto, falta la aprobación del usuario
**Plan:** `../la primera nunca se olvida/docs/PLAN_MIGRACION_ROBLOX.md`, fase 3.

## 1. Para qué

Que se pueda **jugar una partida entera con Alucard contra la horda** en Studio, con el servidor como autoridad. Es el primer
momento en que The Last Gate "se juega", y deja el esqueleto (enemigos reales, disparo validado, habilidades, vidas, Game
Over) sobre el que se montan los otros dos personajes, los jefes y la economía.

Prioridad del usuario: primero la lógica del servidor, después los efectos y sonidos, y el escenario al final. **En esta fase
no hay diseño ni efectos:** todo lo visual es provisional (líneas, bloques, texto).

## 2. Objetivos

1. Moverse con el personaje de Roblox a la velocidad de Alucard, cámara en tercera persona y primera persona (alternar con una tecla, como `CameraFollow` de Unity).
2. Controles de teclado/ratón, mando y pantalla táctil para: disparar, recargar, Q, E, F y cambiar de cámara.
3. **Dos pistolas** que se turnan (12 | 12), semiautomáticas, con cadencia, recarga y su punto de relleno (`ammoFillPoint`), igual que en Unity.
4. **Sangrado** del disparo básico, con el tope de pilas según el nivel de sangrado del perfil.
5. **Q Disparo pesado, E Niebla y F Río de sangre** con los números de los datos generados y los rangos del perfil.
6. Enemigos reales: los de la horda del prototipo ahora tienen vida, reciben daño, sangran, mueren y golpean al portón y al jugador.
7. Rondas reales de la zona 1 en modo Normal (`RoundPlanner` + `WaveBuilder`), vida del portón, vida del jugador y Game Over.
8. Todo lo que vale lo decide el servidor (sección 4 del plan): munición, cadencia, daño, enfriamientos, vida.

## 3. Fuera de esta fase (a propósito)

- **Efectos del árbol de Alucard** (los 22 efectos de `AlucardTreeMath`): van con la ventana del árbol (fase 6). Decisión del usuario (opción A). El código deja un lugar claro donde se aplicarán (los mismos puntos que en Unity: `AfterBulletHit`, `ConsumeAmbush`, `Ricochet`...), pero no los implementa.
- XP, nivel, puntos, dinero/oro, mejoras de arma, estación, ventanas de la UI: fase 6. Las mejoras de arma están en nivel 0.
- IA completa de los enemigos (perseguir al jugador, anti-kiting, volador, lanzador, jefes y sus habilidades): fase 4. Aquí los enemigos van al portón y golpean al jugador si lo tienen al alcance (D11), sin perseguirlo.
- Guts y Frieren: fase 5.
- Lobby, matchmaking, selección de personaje, zonas 2 y 3: más adelante. La partida arranca en la misma place.
- Modelos, animaciones, VFX, sonidos, HUD con diseño. **Anti-objetivo:** gastar tiempo en el aspecto de algo.

## 4. Restricciones

- Reglas del repo (`CLAUDE.md`): el código va por archivos y Rojo; `Shared/` no requiere `Server/` ni `Client/`; `--!strict` en `Shared/`; los números salen de `GameData` (nunca escritos a mano); unidades de Unity en metros, a studs con `Units.ToStuds` (D64).
- Las reglas ya traducidas se usan tal cual (`BarrelMagazines`, `BleedStacks`, `AbilityCharges`, `AbilityCooldown`, `TimedEffect`, `AbilityDefinition`, `WeaponDefinition`, `Progression`, `EnemyStackRules`, `FlowField`, `RoundPlanner`, `WaveBuilder`, `SpawnArea`, `HordeSnapshot`).
- Los enemigos siguen siendo **posiciones en el servidor**, sin `Humanoid` ni piezas (fase 2): por eso el servidor no puede hacer un raycast normal contra ellos.
- Debe aguantar 1 a 4 jugadores (D53), aunque en esta fase se pruebe con uno.

## 5. Enfoques considerados para el impacto de las balas

| Opción | Cómo | A favor | En contra |
|---|---|---|---|
| **1. El cliente dice a quién le dio y el servidor lo revisa** (**elegida por el usuario**) | El cliente calcula el impacto contra lo que ve y manda el id del enemigo; el servidor valida cadencia, munición, existencia, alcance, ángulo y línea de visión | Se siente bien con lag; barato | Un tramposo puede apuntar perfecto (no puede pegar más rápido, más lejos ni a través de paredes) |
| 2. El servidor calcula todo con las posiciones de ahora | Rayo contra las esferas de los enemigos en el servidor | Lo más seguro y simple | Falla aunque en pantalla le diste (los enemigos se ven 100-150 ms atrasados) |
| 3. El servidor rebobina | Historial de posiciones y rayo al momento del disparo | Justo y seguro | Lo más complejo; memoria y CPU con 150 enemigos |

## 6. Diseño

### 6.1 Piezas nuevas

**`Shared/` (lógica pura, con tests, primero el test):**
- `Rules/RaySphere`: distancia a lo largo de un rayo hasta una esfera (o `nil`). La usan el cliente (elegir el enemigo apuntado) y el servidor (validar).
- `Rules/HitValidation`: dado el origen y la dirección que manda el cliente, la posición del personaje en el servidor, la del enemigo y su radio, decide si el impacto es creíble. Comprueba: el origen está cerca de la cabeza del personaje, el enemigo está dentro del alcance del arma, y el ángulo entre la dirección y el enemigo cabe en su radio **más un margen** por el retraso. Los márgenes son constantes con nombre en el módulo (llamada del constructor, ver 8).
- `Rules/PistolState` (o el nombre que mejor siga a Unity): la parte de `Shooting` que no depende de Unity para un arma con cargadores: disparar según la cadencia, empezar a recargar (manual o al vaciarse), terminar la recarga, y el punto de relleno (`ammoFillPoint`), con el tiempo pasado como parámetro (sin `os.clock` adentro). Traducido de la lógica de `Shooting.cs`/`WeaponState.cs` con sus tests de Unity si los hay.
- `Net/Remotes`: un solo lugar con los RemoteEvents de la fase (ver 6.3).

**`Server/`:**
- `Enemies/EnemyService`: sale del prototipo `HordePrototype` (mapa, campo de flujo, separación, apilado, paquetes a 15 Hz), ahora con: vida por enemigo (según su definición y el multiplicador de la ronda), `BleedStacks` por enemigo con su tick, daño, muerte, golpe al portón y al jugador al alcance (`attackReach`, `damageInterval`, D11). Expone `Get(id)`, `Damage(id, amount)`, `ApplyBleed(id, stacks, cap, perStack)` y `InRadius(pos, radius)`. El prototipo se queda o se borra (llamada del constructor; lo que no se puede es que haya dos simulaciones).
- `Round/RoundService`: arranca la partida (zona 1, modo Normal, número de jugadores), lanza las rondas con `RoundPlanner`/`WaveBuilder`/`SpawnArea`, lleva la vida del portón y decide el Game Over. Permite volver a empezar sin cerrar Play (un botón o tecla de prueba).
- `Combat/PlayerCombat`: el estado de combate de cada jugador (pistolas, sangrado, habilidades, niebla, definitiva) y el manejo de las peticiones del cliente. Lee los rangos y el nivel de sangrado del perfil (`PlayerData.Get`).

**`Client/`:**
- `Input`: un mapa de acciones (disparar, recargar, Q, E, F, cámara) para teclado/ratón, mando y botones táctiles en pantalla. Cómo exactamente (Input Action System o ContextActionService), lo decide el constructor con la skill `roblox-input`.
- `Camera`: tercera persona sobre el hombro y primera persona, con una tecla para alternar (Unity: `ToggleView`). Con la skill `roblox-camera`.
- `Combat`: al disparar, hace el rayo desde el centro de la pantalla contra el mapa y contra las esferas de los enemigos **tal como el cliente los dibuja** (`HordeRenderer`), elige el más cercano y manda la petición. Muestra la bala al instante (predicción) y la munición prevista; si el servidor rechaza, se corrige con su estado.
- `DebugHud`: texto plano sin diseño: munición "12 | 12", "Recargando", enfriamientos de Q/E/F, vida del jugador, vida del portón, ronda y "Game Over". Se reemplaza en la fase 6.
- `HordeRenderer` ya existe: deja de depender del atributo de prototipo y expone las posiciones dibujadas (para el rayo del cliente).

### 6.2 El disparo, paso a paso

1. El cliente, al apretar disparar: si la predicción dice que hay bala y pasó la cadencia, hace el rayo, dibuja la línea provisional y manda `Fire(origen, dirección, enemyId?)` (`enemyId` es `nil` si no le dio a nadie).
2. El servidor (`PlayerCombat`): rechaza si el jugador está muerto, en niebla o recargando; si no pasó la cadencia (con una tolerancia pequeña por el jitter de la red); si no hay bala. Si todo está bien, gasta la bala del cañón que toca (`BarrelMagazines.TryFire`).
3. Si trae `enemyId`: el enemigo debe existir y vivir, `HitValidation` debe aceptar el impacto y no puede haber una pared entre el origen y el enemigo (raycast del servidor contra el mapa, excluyendo personajes). Si pasa, daño del arma (`WeaponDefinition.DamageAt(Pistola, 0)`) y sangrado como `AfterBulletHit` de Unity (con la definitiva activa: sangrado doble, explosión en área y robo de vida).
4. Si falla la validación, la bala igual se gasta (el disparo existió) y el impacto se descarta. Se cuenta el rechazo para depurar.
5. Al quedarse sin balas se recarga sola, como en Unity; también con la tecla de recargar.

**Estado que ve el cliente:** atributos en el `Player` (munición de cada cañón, recargando, rango y "listo en" de cada habilidad, niebla y definitiva activas), la vida en el `Humanoid`, la vida del portón y la ronda en atributos de `workspace` (o una carpeta replicada). Así se replican solos (plan, sección 4).

### 6.3 Peticiones del cliente (RemoteEvents)

| Remote | Argumentos | Validación en el servidor |
|---|---|---|
| `Fire` | origen, dirección, enemyId? | tipos (Vector3 finitos, dirección normalizable, id entero), cadencia, munición, estado, `HitValidation`, línea de visión |
| `Reload` | — | no está lleno, no está recargando |
| `CastAbility` | slot (1-3), origen, dirección, enemyId? | slot válido, rango ≥ 1, carga disponible, partida empezada (en Unity, solo desde la primera oleada), no en niebla (salvo cortar la niebla, que es del árbol: fuera), para la Q el mismo `HitValidation` con el alcance de la habilidad |

Todo Remote valida tipos y tiene un tope de peticiones por segundo por jugador (skill `roblox-networking`). Los mensajes del servidor al cliente que hagan falta (por ejemplo "impacto confirmado" para los números de daño de más adelante) se agregan solo si se necesitan; en esta fase alcanza con los atributos y los paquetes de la horda.

### 6.4 Habilidades (números de `Generated/Abilities`)

Las tres siguen a `PlayerAbilities.cs` de Unity sin los bonos del árbol:

- **Q Disparo pesado (`DisparoPesado`):** una bala de `DamageFor(daño de la bala, rango)` contra el enemigo apuntado (alcance `range`), +`bleedStacks` pilas. No gasta munición. Enfriamiento `CooldownAt(rango)` con `AbilityCharges`.
- **E Niebla (`Niebla`):** `DurationAt(rango)` segundos invulnerable y `SpeedMultiplierAt(rango)` de velocidad (el servidor cambia `WalkSpeed`); no puede disparar ni usar otras habilidades; al empezar suma `bleedStacks` a los enemigos a `radius`. Los enemigos no tienen cuerpo físico, así que no hay colisiones que apagar.
- **F Río de sangre (`Definitiva`):** `DurationAt(rango)` segundos. Un río de radio `radius` que sigue al jugador suma `bleedStacks` pilas a los de adentro cada `riverTickSeconds`. Cada bala básica que pega: sangrado `BoostedBleed`, explosión de radio `explosionRadius` con `ExplosionDamageFor` y `explosionBleedStacks`, y cura `LifeStealAt(rango)` de todo el daño hecho (`HealFromDamage`).
- Los rangos vienen del perfil (`abilityRanks`); el tope por nivel es el de `Progression`. Un rango 0 = la habilidad no se puede usar.

### 6.5 Vida, portón y Game Over

- El jugador usa el `Humanoid` de Roblox con `MaxHealth` = `maxHealth` de Alucard (100) y `WalkSpeed` = `Units.ToStuds(moveSpeed)`. El daño lo aplica solo el servidor; la regeneración por defecto de Roblox se apaga. La niebla lo hace invulnerable.
- El portón tiene vida en el servidor (en Unity, `BaseHealth`; valor inicial: el de la escena de Unity o, si no se puede leer, 100 y queda anotado como provisional). Los enemigos que llegan lo golpean con su `damage` cada `damageInterval`.
- **Caído y revivir (decidido por el usuario, 2026-11-29):** en Unity, si el jugador muere se acaba la partida; en Roblox no. El jugador que llega a 0 queda **caído**: no se mueve, no dispara, los enemigos lo ignoran, y aparece un **círculo en el suelo** a su alrededor. **Otro jugador** que se quede dentro del círculo lo revive. El **Game Over es solo cuando cae el portón**.
  - **Propuesta del diseño (números a confirmar):** revivir pide estar **3 s** dentro del círculo (radio 2 m); salir del círculo pausa el avance (no lo reinicia) y varios compañeros adentro no lo aceleran; el revivido vuelve con el **50%** de la vida. Si nadie lo revive en **20 s**, o si juega solo, reaparece delante del portón con la vida llena (a los 5 s si está solo). Los números van como constantes con nombre en una regla pura (`Rules/ReviveRules`, con tests).
  - El círculo es una pieza plana provisional y el avance se muestra en el texto del HUD (sin diseño).
- **Más jugadores, más vida en los enemigos:** ya lo hace `RoundPlanner` (D61: +50% de vida y +25% de enemigos por cada jugador extra). `RoundService` le pasa la cantidad de jugadores **al empezar cada ronda**, así que si alguien entra o sale, cambia desde la ronda siguiente.
- Game Over: los enemigos se detienen, el servidor avisa a todos (atributo o evento) y el HUD lo muestra; una tecla o botón de prueba vuelve a empezar.

### 6.6 Pruebas en Studio

- El perfil nuevo tiene los rangos en 0, y en esta fase no hay forma de comprarlos. **Solo en Studio**, un atributo (p. ej. `RangosDePrueba = "3,3,1"` y `NivelSangradoDePrueba`) pone esos rangos en la partida **sin guardarlos** en el perfil.
- El punto de aparición de los jugadores se mueve delante del portón (z ≈ -82), pendiente del mapa de prueba.

## 7. Cómo se verifica

- Tests de Jest para todo lo nuevo de `Shared/` (RaySphere, HitValidation, el estado de las pistolas), primero el test (verlo fallar). `bash scripts/verificar.sh` y la suite completa sin `failedSuites`.
- Una prueba en Play en Studio que responda: ¿se juega una ronda entera con Alucard? Disparo que pega y que falla, recarga, Q/E/F con rango, sangrado que mata, daño al portón y al jugador, reaparición y Game Over. Con la consola sin errores y el contador de rechazos de impactos en ~0 jugando normal.
- Medir otra vez el tiempo del servidor con 150 enemigos ahora que tienen vida y sangrado (no debería subir mucho respecto a la fase 2).
- El input real (teclado, mando, táctil) lo prueba el usuario a mano; lo que no se pueda probar desde el MCP se dice como "no verificado".

## 8. Lo que queda a criterio del constructor

- Los nombres finales de los módulos y cómo se reparte el código dentro de `Server/` y `Client/` (skill `roblox-architecture`).
- Los márgenes de `HitValidation` (distancia del origen a la cabeza, margen angular, tolerancia de cadencia) y el tope de peticiones por segundo: valores razonables con nombre, ajustables.
- El radio de impacto de cada enemigo a partir de su tamaño en los datos.
- Cómo se dibujan la línea de la bala, el río y la niebla: lo más simple que se entienda (es provisional).
- Si `HordePrototype` se borra o queda como herramienta de medición aparte.

## 9. Decisiones de esta conversación

- 2026-11-29: el usuario eligió **A** (kit base con rangos y nivel de sangrado; efectos del árbol en la fase 6) y la **opción 1** del impacto (el cliente dice a quién le dio y el servidor lo revisa).
- 2026-11-29: nada de diseño ni efectos en esta fase (lo pidió el usuario).
- 2026-11-29: el jugador que muere queda caído con un círculo para que otro jugador lo reviva; con más jugadores, más vida en los enemigos (el usuario). El Game Over es solo cuando cae el portón.
