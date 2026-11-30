# Fase 3: jugador y Alucard — plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Objetivo:** jugar una partida entera con Alucard contra la horda en Studio, con el servidor como autoridad y sin nada de diseño ni efectos.

**Arquitectura:** las reglas nuevas y comprobables van en `Shared/Rules` con tests (RaySphere, HitValidation, PistolState, AlucardKit, ReviveRules, RateLimiter). El servidor tiene cuatro servicios: `EnemyService` (la horda del prototipo, ahora con vida y sangrado), `RoundService` (rondas, portón, Game Over), `PlayerCombat` (pistolas y Q/E/F) y `PlayerLife` (vida, caído, revivir). El cliente hace el input, la cámara, el rayo contra los enemigos dibujados y un HUD de texto.

**Tecnologías:** Luau `--!strict`, Rojo 7.7, Jest-Lua 3.21 (en Studio), GoodSignal, ProfileStore. MCP `Roblox_Studio` para tests, Play y consola.

**Diseño:** `docs/superpowers/specs/2026-11-29-fase3-jugador-alucard-design.md` (leerlo junto con este plan).

## Restricciones globales

- `CLAUDE.md` del repo manda: código solo por archivos (Rojo), nunca `multi_edit` sobre scripts; `Shared/` no requiere `Server/` ni `Client/`; `--!strict` en `Shared/`; cabecera `-- Traducido de ...cs (Unity).` cuando se traduce; métodos en PascalCase; índices desde 1; "ninguno" = `nil`.
- Números solo de `GameData` (`GameData.Weapon("Pistola")`, `GameData.Ability("DisparoPesado"|"Niebla"|"Definitiva")`, `GameData.Character("alucard")`, `GameData.Enemy(id)`). Metros en los datos, studs en el mundo con `Units.ToStuds`.
- `Mathf.RoundToInt` en vez de `math.round` en todo número que venga de Unity.
- **No hacer commits** (el usuario hace los suyos). Donde la skill pondría "commit", aquí es "verificar".
- **Nada de diseño ni efectos**: piezas planas, líneas y `TextLabel` sin estilo.
- Fuera de la fase: efectos del árbol, XP/dinero/mejoras, IA completa (perseguir), jefes con habilidades, Guts y Frieren.
- Verificación de cada tarea con código: `bash scripts/verificar.sh` → "Todo bien." y en Studio (modo Edit) `return require(game.ServerStorage.Tests.RunTests:Clone())()` → `success = true` y `failedSuites = 0`.
- Antes de cada Play en Studio, avisar al usuario y confirmar que no está probando él (estado con `get_studio_state`).

## Puntos a vigilar en la revisión

1. **Petición con basura** (NaN, `inf`, dirección cero, id que no es entero, slot 0 o 4): el servidor la descarta sin error en la consola. Test en la tarea 1 (`HitValidation`) y en la tarea 5 (`RateLimiter`/validación de tipos).
2. **Enemigo que muere entre que el cliente dispara y llega la petición:** la bala se gasta y no pasa nada más (no error por `nil`). Lo cubre el paso de verificación en Play de la tarea 8.
3. **Recargar justo cuando el cargador se vacía y apretar disparar al mismo tiempo:** nunca hay balas negativas ni recarga doble. Test en la tarea 2.
4. **El último jugador cae estando solo y el portón sigue en pie:** reaparece a los 5 s y la partida sigue (no queda trabado caído). Test en la tarea 4 (`ReviveRules`).
5. **Volver a empezar después del Game Over** sin cerrar Play: no quedan enemigos, estados de niebla/definitiva ni conexiones duplicadas. Paso de verificación de la tarea 10.

---

### Tarea 1: RaySphere y HitValidation

**Archivos:**
- Crear: `src/Shared/Rules/RaySphere.luau`, `src/Shared/Rules/HitValidation.luau`
- Test: `tests/Rules/RaySphere.spec.luau`, `tests/Rules/HitValidation.spec.luau`

**Interfaces:**
- Produce: `RaySphere.Cast(origin: Vector3, direction: Vector3, center: Vector3, radius: number): number?`: la distancia a lo largo de `direction` (normalizada adentro con `Mathf.Normalize`) hasta la primera intersección con la esfera; si el origen está adentro de la esfera, 0; `nil` si no la toca, si está detrás o si la dirección es cero.
- Produce: `HitValidation.Check(input: HitValidation.Input): (boolean, string?)` con `export type Input = { Origin: Vector3, Direction: Vector3, Head: Vector3, Target: Vector3, Radius: number, Range: number }` (todo en studs). Devuelve `true` o `false, motivo` (`"origen"`, `"direccion"`, `"alcance"`, `"apunte"`).
- Constantes con nombre: `HitValidation.MaxOriginOffset = 8` (studs entre el origen que manda el cliente y la cabeza en el servidor), `HitValidation.LagMargin = 4` (studs extra de radio y de alcance por el retraso).

- [ ] **Paso 1: test de RaySphere que falla.** Casos: rayo de `(0,0,0)` hacia `(0,0,1)` contra una esfera en `(0,0,10)` de radio 1 → `9` (`toBeCloseTo(9, 5)`); la misma esfera en `(0,0,-10)` → `nil`; esfera en `(3,0,10)` radio 1 → `nil`; origen dentro de la esfera → `0`; dirección `Vector3.zero` → `nil`; dirección sin normalizar `(0,0,5)` da lo mismo que `(0,0,1)`.
- [ ] **Paso 2: correr la suite en Studio y ver que falla** (`failedSuites` ≥ 1 porque falta el módulo).
- [ ] **Paso 3: implementar `RaySphere.Cast`** (cuadrática estándar con la dirección normalizada).
- [ ] **Paso 4: test de HitValidation que falla.** Con `Head = (0,5,0)`, `Target = (0,5,30)`, `Radius = 2`, `Range = 100`: dirección `(0,0,1)` y origen en la cabeza → `true`; origen a 9 studs de la cabeza → `false, "origen"`; `Range = 20` → `false, "alcance"`; `Range = 26` (dentro de 30 - 2 - LagMargin... alcanza porque 30 ≤ 26 + 4) → `true`; dirección `(1,0,1)` (45°, pasa a ~21 studs del centro) → `false, "apunte"`; dirección que pasa a 5 studs del centro (radio 2 + margen 4 = 6) → `true`; dirección `(0/0, 0, 1)` (NaN) o `Vector3.zero` → `false, "direccion"`; `Origin` con `math.huge` → `false, "origen"`.
- [ ] **Paso 5: implementar `HitValidation.Check`**: rechaza componentes no finitos (NaN o ±inf) en `Origin` y `Direction`; distancia `Origin`–`Head` ≤ `MaxOriginOffset`; distancia `Origin`–`Target` ≤ `Range + LagMargin + Radius`; `RaySphere.Cast(Origin, Direction, Target, Radius + LagMargin) ~= nil`.
- [ ] **Paso 6: `bash scripts/verificar.sh` y la suite en Studio pasan.**

### Tarea 2: PistolState (cadencia y recarga)

**Archivos:**
- Crear: `src/Shared/Rules/PistolState.luau` (cabecera: `-- Traducido de la parte de pistolas de Assets/Scripts/Gameplay/Player/Shooting.cs (Update y Reload) (Unity).`)
- Test: `tests/Rules/PistolState.spec.luau`

**Interfaces:**
- Consume: `BarrelMagazines.new(barrels, size)`, `:TryFire()`, `:Refill()`, `:IsFull()`, `:IsEmpty()`, `:AmmoOf(i)`.
- Produce: `PistolState.new(fireInterval: number, reloadTime: number, fillPoint: number, barrels: number, magazineSize: number): PistolState`, y los métodos:
  - `:TryFire(now: number, tolerance: number?): (boolean, number?)`: `false` si está recargando o si `now < nextFire - (tolerance or 0)`; si los cargadores están vacíos, empieza la recarga y devuelve `false`; si no, gasta la bala (`TryFire` de los cargadores), pone `nextFire = now + fireInterval` y devuelve `true, cañón`.
  - `:TryReload(now: number): boolean`: `false` si ya recarga o si está lleno.
  - `:Update(now: number)`: al pasar `reloadStart + reloadTime * fillPoint`, rellena; al pasar `reloadStart + reloadTime`, termina la recarga.
  - `:IsReloading(): boolean`, `:Magazines(): BarrelMagazines`.
- Números de la Pistola: `fireRate = 0.2`, `reloadTime = 1.5`, `ammoFillPoint = 0.7`, 2 cañones de 12.

- [ ] **Paso 1: tests que fallan.** "dispara y espera la cadencia": `TryFire(0)` → `true, 1`; `TryFire(0.1)` → `false`; `TryFire(0.2)` → `true, 2`. "con tolerancia acepta un poco antes": `TryFire(0.17, 0.05)` tras disparar en 0 → `true`. "vaciar los 24 dispara la recarga sola": 24 disparos a 0,2 s → el 25.º devuelve `false` y `IsReloading()` es `true`. "el cargador se llena en el 70% y la recarga termina al 100%": recarga en t=10 → `Update(11.04)` sigue con 0 balas; `Update(11.06)` → 12 y 12 y `IsReloading()` true; `Update(11.5)` → `IsReloading()` false. "no dispara recargando": `TryFire` durante la recarga → `false`. "no recarga lleno ni dos veces": `TryReload` con lleno → `false`; tras un disparo, `TryReload(t)` → `true` y `TryReload(t)` otra vez → `false`. **Punto 3:** vaciar los cargadores y en el mismo `now` llamar a `TryReload` y `TryFire` en los dos órdenes → nunca balas < 0 y una sola recarga en curso.
- [ ] **Paso 2: ver que fallan en Studio.**
- [ ] **Paso 3: implementar `PistolState`** sin `os.clock` adentro (el tiempo siempre entra como parámetro).
- [ ] **Paso 4: verificar.sh y la suite pasan.**

### Tarea 3: AlucardKit (cuentas de las habilidades sin el árbol)

**Archivos:**
- Crear: `src/Shared/Rules/AlucardKit.luau` (cabecera: `-- Traducido de las partes de Alucard de Assets/Scripts/Gameplay/Player/PlayerAbilities.cs (Unity), sin los bonos del árbol.`)
- Test: `tests/Rules/AlucardKit.spec.luau`

**Interfaces:**
- Consume: `AbilityDefinition.DamageFor`, `.BoostedBleed`, `.ExplosionDamageFor`, `.LifeStealAt`, `WeaponDefinition.BleedPerHitAt`, `BleedStacks.DamagePerStack`, `BleedStacks.CapForLevel`.
- Produce:
  - `AlucardKit.HeavyShotDamage(ability: any, bulletDamage: number, rank: number): number` (= `AbilityDefinition.DamageFor(ability, bulletDamage, rank)`).
  - `AlucardKit.BulletHit(weapon: any, weaponLevel: number, ultimate: any?): { Stacks: number, Splash: number, SplashRadius: number, SplashStacks: number }`: sin definitiva, `Stacks = BleedPerHitAt(weapon, level)` y `Splash = 0`; con definitiva, `Stacks = BoostedBleed(ult, stacks)`, `Splash = ExplosionDamageFor(ult, bullet)`, `SplashRadius = ult.explosionRadius` (metros), `SplashStacks = ult.explosionBleedStacks`.
  - `AlucardKit.LifeSteal(ultimate: any, rank: number, damageDealt: number): number` (= `max(0, RoundToInt(damage * Clamp01(LifeStealAt(ult, rank))))`).
- [ ] **Paso 1: tests que fallan** con los datos reales: Pistola nivel 0 (daño 10): `HeavyShotDamage(DisparoPesado, 10, 1)` = `AbilityDefinition.DamageFor(DisparoPesado, 10, 1)` y además `60` (`damageMultiplier = 6`; si el rango 1 cambia el multiplicador en `AbilityDefinition`, poner el número que da y anotar por qué); `BulletHit` sin definitiva → `Stacks` = `BleedPerHitAt(Pistola, 0)`, `Splash = 0`; con `Definitiva` → `Stacks` doble, `Splash = 6` (60% de 10), `SplashRadius = 2.5`, `SplashStacks = 2`; `LifeSteal(Definitiva, 1, 16)` = `RoundToInt(16 * LifeStealAt(Definitiva, 1))`.
- [ ] **Paso 2: ver que fallan.**
- [ ] **Paso 3: implementar.**
- [ ] **Paso 4: verificar.sh y la suite pasan.**

### Tarea 4: ReviveRules (caído y revivir)

**Archivos:**
- Crear: `src/Shared/Rules/ReviveRules.luau` (nuevo, no viene de Unity)
- Test: `tests/Rules/ReviveRules.spec.luau`

**Interfaces:**
- Produce constantes: `ReviveRules.ReviveSeconds = 3`, `ReviveRules.CircleRadius = 2` (metros), `ReviveRules.ReviveHealthFraction = 0.5`, `ReviveRules.BleedOutSeconds = 20`, `ReviveRules.SoloRespawnSeconds = 5`.
- Produce: `ReviveRules.new(downedAt: number, solo: boolean): Downed` con:
  - `:Advance(dt: number, helperInside: boolean)`: suma `dt` al avance solo si hay un compañero adentro (varios = igual que uno; salir pausa, no reinicia).
  - `:Progress(): number` (0 a 1), `:IsRevived(): boolean` (avance ≥ `ReviveSeconds`).
  - `:ShouldRespawn(now: number): boolean`: `true` si `solo` y pasaron `SoloRespawnSeconds`, o si no es solo y pasaron `BleedOutSeconds` sin revivir.
- [ ] **Paso 1: tests que fallan.** Revive tras 3 s adentro (`Advance(1, true)` tres veces → `IsRevived()`); salir pausa (`Advance(1,true)`, `Advance(5,false)`, `Advance(2,true)` → revivido, `Progress` nunca bajó); sin compañero no avanza; con compañeros se desangra a los 20 s (`ShouldRespawn(19.9)` false, `ShouldRespawn(20)` true desde `downedAt = 0`); **punto 4:** solo → `ShouldRespawn(5)` true y `ShouldRespawn(4.9)` false.
- [ ] **Paso 2: ver que fallan.**
- [ ] **Paso 3: implementar.**
- [ ] **Paso 4: verificar.sh y la suite pasan.**

### Tarea 5: Remotes y RateLimiter

**Archivos:**
- Crear: `src/Shared/Net/Remotes.luau`, `src/Shared/Rules/RateLimiter.luau`
- Test: `tests/Rules/RateLimiter.spec.luau`

**Interfaces:**
- Produce: `Remotes.Get(name: "Fire" | "Reload" | "CastAbility" | "Restart"): RemoteEvent`: en el servidor crea los `RemoteEvent` en `ReplicatedStorage.Remotes` (una carpeta) la primera vez; en el cliente espera con `WaitForChild`. `Remotes.HordeSnapshot(): UnreliableRemoteEvent` igual (nombre `HordaSnapshot`, el del prototipo).
- Produce: `RateLimiter.new(perSecond: number, burst: number): RateLimiter` con `:Allow(now: number): boolean` (cubeta de fichas). Topes que usará el servidor: `Fire` 15/s con ráfaga 5, `CastAbility` 5/s con ráfaga 3, `Reload` y `Restart` 2/s con ráfaga 2.
- Produce: `RateLimiter.IsFiniteVector(v: any): boolean` y `RateLimiter.IsSlot(v: any): boolean` (entero de 1 a 3), helpers de validación de tipos para los remotes.
- [ ] **Paso 1: tests que fallan.** `new(15, 5)`: 5 `Allow(0)` seguidos → true, el 6.º → false; `Allow(1/15)` → true otra vez. `IsFiniteVector(Vector3.new(1,2,3))` true; con NaN, con `math.huge`, con `"texto"` y con `nil` → false. `IsSlot(1)` y `IsSlot(3)` true; `IsSlot(0)`, `IsSlot(4)`, `IsSlot(1.5)`, `IsSlot("1")` false.
- [ ] **Paso 2: ver que fallan.**
- [ ] **Paso 3: implementar** `RateLimiter` y `Remotes` (Remotes sin test: se verifica en Play en la tarea 8).
- [ ] **Paso 4: verificar.sh y la suite pasan.**

### Tarea 6: EnemyService (la horda con vida)

**Archivos:**
- Crear: `src/Server/Enemies/EnemyService.luau` (ModuleScript)
- Modificar: `src/Server/Horde/HordePrototype.server.luau` → **borrarlo** (su lógica pasa a `EnemyService`; los números medidos ya están en el plan).

**Interfaces:**
- Consume: `FlowField`, `EnemyStackRules`, `SpawnArea`, `HordeSnapshot`, `BleedStacks`, `GameData.Enemy`, `Units`, `Remotes.HordeSnapshot()`.
- Produce (servidor):
  - `EnemyService.Start(map: { Ground: BasePart, Gate: BasePart, SpawnZone: BasePart, Blocked: { BasePart } })`: arma el campo de flujo (como el prototipo) y conecta el `Heartbeat`.
  - `EnemyService.Spawn(enemyId: string, healthScale: number): number`: id de red (u16, el del paquete), con vida `RoundToInt(def.maxHealth * healthScale)`. Publica en `ReplicatedStorage` el atributo `HordaTipos` (JSON de ids, como el prototipo) cuando aparece un tipo nuevo.
  - `EnemyService.Get(id: number): Enemy?` con `export type Enemy = { Id: number, Def: any, Health: number, MaxHealth: number, Position: Vector3, HitRadius: number, Bleed: BleedStacks }`. `Position` es el centro del cuerpo en studs (con la altura de apilado y de vuelo). `HitRadius = Units.ToStuds(0.8) * escala` (1, 1,5 minijefe, 2 jefe).
  - `EnemyService.Damage(id: number, amount: number): number` (daño hecho de verdad; si la vida llega a 0, lo saca y dispara `EnemyService.Died`).
  - `EnemyService.ApplyBleed(id: number, stacks: number, cap: number, perStack: number)`: suma pilas; el tick (`Advance` en el `Heartbeat`) hace `Damage(id, TickDamage(perStack))`. Se guarda el `perStack` más alto recibido.
  - `EnemyService.InRadius(center: Vector3, radius: number, exclude: number?): { number }`: ids en el radio, en el plano XZ.
  - `EnemyService.Alive(): number`, `EnemyService.Clear()`, `EnemyService.SetPaused(paused: boolean)`.
  - Señales (GoodSignal): `Died(id: number, def: any)`, `GateHit(damage: number)`, `PlayerHit(player: Player, damage: number)`.
- Comportamiento: caminan por el campo de flujo como el prototipo (separación, apilado, `speed` → studs/s). Al llegar al portón dejan de moverse y disparan `GateHit(def.damageToBase)` cada `damageInterval`. A cada jugador **no caído** cuya posición XZ esté a menos de `Units.ToStuds(def.attackReach) + HitRadius` lo golpean con `PlayerHit(player, def.damageToPlayer)` cada `damageInterval`, sin detenerse (D11). Sin persecución ni ataques a distancia (fase 4). Ya no reaparecen en la zona: mueren o siguen golpeando.
- [ ] **Paso 1: escribir `EnemyService`** partiendo del prototipo (mismos arreglos paralelos y la grilla de separación; el `Heartbeat` mide `HordaServidorMs` y `HordaServidorMaxMs` en atributos de `workspace` igual que antes).
- [ ] **Paso 2: borrar `HordePrototype.server.luau`.** `HordeRenderer` (tarea 9) deja de mirar `PrototipoHorda`.
- [ ] **Paso 3: verificar.sh pasa** (la prueba en Play va en la tarea 10).

### Tarea 7: RoundService (rondas, portón y Game Over)

**Archivos:**
- Crear: `src/Server/Round/RoundService.luau`

**Interfaces:**
- Consume: `RoundPlanner.Build({ Mode = "Normal", Zone = "zona_vampiro", Players = n, Modifiers = {} }, round)` → `{ Groups, ... }`, `RoundPlanner.HealthScale(context, round)`, `WaveBuilder.Interleave(groups)`, `EnemyService.Spawn/Alive/Clear/SetPaused`, señales `EnemyService.GateHit`.
- Produce:
  - `RoundService.Start()`: lee el mapa (`workspace.Blockout`: `BLOCKOUT_Suelo`, `BLOCKOUT_Porton`, `BLOCKOUT_ZonaAparicion` y las demás piezas que colisionan) y llama a `EnemyService.Start`.
  - `RoundService.IsStarted(): boolean` (true desde que empieza la ronda 1; las habilidades lo piden), `RoundService.IsOver(): boolean`.
  - Señales: `GameStarted()`, `GameOver()`, `Restarted()`.
  - Atributos en `workspace`: `Ronda`, `PortonVida`, `PortonVidaMax`, `EnemigosVivos`, `GameOver` (bool).
- Comportamiento: la partida empieza sola 5 s después de que haya al menos un jugador con el perfil cargado (`PlayerData.Loaded`). Cada ronda: `Players` = cantidad de jugadores **al empezar la ronda**, aparecen los enemigos de `Interleave(plan.Groups)` de a poco (20/s, como el prototipo) dentro de `SpawnZone` con `HealthScale`; la ronda termina cuando no queda ninguno, hay una pausa de 5 s y empieza la siguiente. Si un plan trae jefe (`BossFor`), aparece como un enemigo más (sin habilidades, fase 4). Con `IsFinalRound` termina la partida ganada (mismo cierre que el Game Over, con `Victoria = true`). El portón pierde vida con cada `GateHit`; en 0: `SetPaused(true)`, `GameOver = true`, señal `GameOver`. El remote `Restart` (rate limit 2/s) vale solo con `GameOver` o `Victoria` y reinicia todo: `Clear`, vida del portón llena, ronda 0, `Restarted`.
- **Vida del portón:** leer el `maxHealth` del `BaseHealth` de `Assets/Scenes/SampleScene.unity` con el MCP de Unity (`unity_component_get_properties`) si Unity está abierto; si no, `100` con el comentario `-- PROVISIONAL: no se pudo leer la escena de Unity`. Va como constante `RoundService.GateMaxHealth`.
- [ ] **Paso 1: escribir `RoundService`** y llamarlo desde `src/Server/Main.server.luau` después de `PlayerData.Start()`.
- [ ] **Paso 2: verificar.sh pasa.**

### Tarea 8: PlayerCombat y PlayerLife (servidor)

**Archivos:**
- Crear: `src/Server/Combat/PlayerCombat.luau`, `src/Server/Combat/PlayerLife.luau`
- Modificar: `src/Server/Main.server.luau` (llamar a `PlayerLife.Start()` y `PlayerCombat.Start()`)

**Interfaces:**
- Consume: tareas 1-5, `EnemyService`, `RoundService`, `PlayerData.Get(player)` (perfil: `characters.alucard.abilityRanks`, `.bleedLevel`, `.level`), `Progression.RankCapForLevel(kind, level)`, `AbilityCharges`, `TimedEffect`, `AbilityDefinition.CooldownAt/DurationAt/SpeedMultiplierAt`.
- Produce `PlayerLife`:
  - Al aparecer el personaje: `Humanoid.MaxHealth = Health = character.maxHealth` (100), `WalkSpeed = Units.ToStuds(moveSpeed)`, quitar el script `Health` (regeneración de Roblox), `BreakJointsOnDeath = false` y no dejar que el `Humanoid` llegue a `Dead` (la vida baja a 0 por el servidor y el estado lo lleva `PlayerLife`).
  - `PlayerLife.Damage(player, amount)`: ignora si está invulnerable (niebla) o caído; en 0 → caído (`ReviveRules.new(now, solo)`, atributo `Caido = true`, `WalkSpeed = 0`, pieza plana provisional de radio `ReviveRules.CircleRadius` en el suelo).
  - `PlayerLife.Heal(player, amount)`, `PlayerLife.IsDown(player): boolean`, `PlayerLife.SetInvulnerable(player, on: boolean)`, `PlayerLife.SetSpeedMultiplier(player, m: number)`.
  - En el `Heartbeat`: para cada caído, `helperInside` = algún otro jugador no caído a ≤ `ToStuds(CircleRadius)`; revivido → vida `RoundToInt(max * ReviveHealthFraction)`; `ShouldRespawn` → `LoadCharacter` delante del portón con la vida llena. Atributo `ReviveProgreso` (0-1) para el HUD. `solo` = un solo jugador en el servidor.
  - Se conecta a `EnemyService.PlayerHit`.
- Produce `PlayerCombat` (por jugador, en una tabla `[Player] = state`):
  - `state.Pistol = PistolState.new(...)` con la Pistola nivel 0; `BleedCap = BleedStacks.CapForLevel(bleedLevel)`; `PerStack = BleedStacks.DamagePerStack(daño)`; tres `AbilityCharges` configurados con `CooldownAt(rango)` y 1 carga; `Mist` y `Ult` como `TimedEffect`.
  - **Rangos:** los del perfil topados con `RankCapForLevel`. **Solo en Studio**: si `workspace` tiene `RangosDePrueba` (texto `"q,e,f"`, p. ej. `"3,3,1"`) y/o `NivelSangradoDePrueba` (número), esos valores reemplazan a los del perfil en la partida sin tocar el perfil.
  - Remote `Fire(origin, direction, enemyId?)`: rate limit; tipos (`IsFiniteVector`, `enemyId` nil o entero); rechaza si caído, en niebla o la partida no empezó o terminó; `Pistol:TryFire(now, 0.05)`; si trae `enemyId` y `EnemyService.Get` existe: `HitValidation.Check{ Origin, Direction, Head = cabeza del personaje, Target = enemy.Position, Radius = enemy.HitRadius, Range = ToStuds(pistola.range) }` y raycast del servidor del origen al enemigo contra el `Blockout` (filtro: solo el mapa) sin golpe; si pasa → `Damage(id, daño)`, `ApplyBleed(id, hit.Stacks, BleedCap, PerStack)`, y con la definitiva la explosión (`InRadius(Position, ToStuds(SplashRadius), id)`: `Damage(Splash)` + `SplashStacks`) y `PlayerLife.Heal(AlucardKit.LifeSteal(...))` con todo el daño hecho. Rechazos contados en el atributo `ImpactosRechazados` del jugador.
  - Remote `Reload()`: rate limit, `Pistol:TryReload(now)`.
  - Remote `CastAbility(slot, origin?, direction?, enemyId?)`: rate limit, `IsSlot`, rango ≥ 1, `RoundService.IsStarted()`, no caído, no en niebla, `charges:TryUse(now)`. Q: misma validación que `Fire` con `Range = ToStuds(ability.range)`, `Damage(HeavyShotDamage)` + `ApplyBleed(ability.bleedStacks)`, sin gastar munición. E: `Mist:Start(now, DurationAt)`, `SetInvulnerable(true)`, `SetSpeedMultiplier(SpeedMultiplierAt)`, `ApplyBleed(ability.bleedStacks)` a `InRadius(posición, ToStuds(ability.radius))`; al terminar, revertir. F: `Ult:Start(now, DurationAt)`; cada `riverTickSeconds` `ApplyBleed(ult.bleedStacks)` a `InRadius(posición, ToStuds(ult.radius))`.
  - Atributos replicados del jugador: `Municion1`, `Municion2`, `Recargando`, `Rango1..3`, `ListoEn1..3` (`workspace:GetServerTimeNow()` + `RechargeRemaining`), `Niebla`, `Definitiva`. El tiempo del servidor es `workspace:GetServerTimeNow()`.
  - `Restarted` de `RoundService`: rehace el estado de todos (cargadores llenos, cargas llenas, niebla y definitiva apagadas).
- [ ] **Paso 1: escribir `PlayerLife`.**
- [ ] **Paso 2: escribir `PlayerCombat`.**
- [ ] **Paso 3: verificar.sh y la suite pasan.**

### Tarea 9: cliente (horda, input, cámara, disparo y HUD)

**Archivos:**
- Modificar: `src/Client/HordeRenderer.client.luau` → pasar a `src/Client/HordeRenderer.luau` (ModuleScript) sin el atributo `PrototipoHorda`, con `HordeRenderer.Start()` y `HordeRenderer.Visible(): { [number]: { Position: Vector3, Radius: number } }` (posiciones dibujadas este cuadro, id de red → centro y radio, el mismo `HitRadius` que el servidor).
- Crear: `src/Client/Input.luau`, `src/Client/CameraController.luau`, `src/Client/Combat.luau`, `src/Client/UI/DebugHud.luau`
- Modificar: `src/Client/Main.client.luau` (arranca los cinco)

**Interfaces:**
- `Input`: acciones `Fire`, `Reload`, `Ability1`, `Ability2`, `Ability3`, `ToggleView`, `Restart` con señales `Pressed(action)`. Teclado: clic izquierdo, R, Q, E, F, V, Enter (solo con Game Over). Mando: R2, X, B (este), cruceta arriba, cruceta abajo, R3 (como Unity: Q en el botón este, E en la cruceta arriba, F en la cruceta abajo). Táctil: botones en pantalla (disparar, recargar, Q, E, F). Elegir la API leyendo la skill `roblox-input` antes de escribir.
- `CameraController`: tercera persona sobre el hombro con el ratón bloqueado y primera persona; `ToggleView` alterna. Con la skill `roblox-camera`.
- `Combat`: en `Fire` y en la Q hace el rayo desde el centro de la pantalla (`Camera:ViewportPointToRay`), el `workspace:Raycast` contra el mapa y `RaySphere.Cast` contra `HordeRenderer.Visible()`, y elige lo más cercano. Predicción: un `PistolState` local con los mismos números decide si dibujar la línea provisional (pieza fina, 0,08 s) y manda `Fire(origin, direction, enemyId)`; cada vez que cambian los atributos `Municion1/2` o `Recargando` del servidor, el local se ajusta a ellos. `Reload` y `Ability1..3` mandan sus remotes. Sin efectos de E ni F (el estado se ve en el HUD).
- `DebugHud`: un `ScreenGui` con `TextLabel` sin estilo que muestra: `Municion1 | Municion2` (+ "Recargando"), Q/E/F con su rango y los segundos que faltan (`ListoEn - GetServerTimeNow`), vida del jugador, `Caido` y `ReviveProgreso`, `PortonVida / PortonVidaMax`, `Ronda`, `EnemigosVivos`, y "GAME OVER — Enter para reiniciar" o "VICTORIA".
- [ ] **Paso 1: `HordeRenderer` como módulo con `Visible()`.**
- [ ] **Paso 2: `Input` y `CameraController`** (leer antes `roblox-input` y `roblox-camera`).
- [ ] **Paso 3: `Combat` y `DebugHud`; `Main.client` los arranca.**
- [ ] **Paso 4: verificar.sh pasa.**

### Tarea 10: mapa, prueba en Play y notas

**Archivos:**
- Studio (por `execute_luau`): mover el `SpawnLocation` delante del portón (z ≈ -82, mirando al norte).
- Modificar: `../la primera nunca se olvida/notas/REGISTRO_DE_CAMBIOS.md` ("Dónde nos quedamos" + historial) y `../la primera nunca se olvida/docs/PLAN_MIGRACION_ROBLOX.md` (estado de la fase 3 y una línea en el registro de sincronización).

- [ ] **Paso 1: mover el `SpawnLocation`** y guardar la place (`save_place`) con permiso del usuario.
- [ ] **Paso 2: avisar al usuario, confirmar que Studio está en Edit y que Rojo está conectado; poner `RangosDePrueba = "3,3,1"` en `workspace`; entrar en Play.**
- [ ] **Paso 3: una sola prueba que responda "¿se juega una ronda entera con Alucard?"**, con `execute_luau` en Server/Client y `get_console_output`: disparar al enemigo más cercano llamando a la lógica del cliente (impacto aceptado: baja su vida); disparar de espaldas (rechazado: `ImpactosRechazados` sube y la vida no cambia); vaciar los 24 y comprobar la recarga (12 y 12 a ~1,05 s); Q, E, F con sus atributos `ListoEn`; un enemigo que muere por sangrado; el portón pierde vida; dañar al jugador hasta 0 → `Caido`, y solo → reaparece a los 5 s; bajar el portón a 0 → `GameOver`; `Restart` → ronda 1 sin enemigos viejos ni niebla/definitiva activas (**punto 5**). Consola sin errores.
- [ ] **Paso 4: medir con 150 enemigos** (`HordaServidorMs`/`HordaServidorMaxMs`) y compararlo con la tabla de la fase 2 del plan.
- [ ] **Paso 5: salir de Play**, quitar `RangosDePrueba` si el usuario no lo quiere puesto, y anotar en el registro y en el plan lo hecho, lo medido y lo que queda **sin verificar** (input real de teclado/mando/táctil y la sensación del disparo con lag: los prueba el usuario a mano).
