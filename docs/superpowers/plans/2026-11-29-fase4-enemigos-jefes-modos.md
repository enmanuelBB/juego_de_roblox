# Fase 4: enemigos, jefes y modos Normal y Endless — plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Objetivo:** enemigos con la IA de Unity (persiguen, se cansan, disparan), jefes con sus 5 habilidades y los modos Normal (con tiempo extra, récord y desbloqueo de zonas) y Endless, sin diseño ni efectos.

**Arquitectura:** tres reglas puras con tests (`ChaseRules`, `ProjectileMath`, `RunRecords`). En el servidor, `EnemyService` gana la persecución, el ataque a distancia y los ganchos que necesitan los jefes; `ProjectileService` simula los proyectiles y avisa a los clientes con dos RemoteEvents; `BossBrain` ejecuta las habilidades de cada jefe; `RoundService` suma modos, tiempo extra, récords y desbloqueos. En el cliente, `ProjectileRenderer` y el HUD de texto.

**Tecnologías:** Luau `--!strict`, Rojo, Jest-Lua en Studio, GoodSignal, MCP `Roblox_Studio`.

**Diseño:** `docs/superpowers/specs/2026-11-29-fase4-enemigos-jefes-modos-design.md` (leerlo junto con este plan). Base: fase 3 (`docs/superpowers/specs/2026-11-29-fase3-jugador-alucard-design.md`).

## Restricciones globales

- Las de la fase 3: `CLAUDE.md` del repo; código solo por archivos; `Shared/` puro y `--!strict`; números de `GameData` (los de cada jefe en `def.abilities[i]`: `kind`, `minHealthFraction`, `maxHealthFraction`, `interval`, `telegraphSeconds`, `chargeSeconds`, `chargeSpeed`, `chargeDamage`, `chargeRange`, `summonCount`, `summon`, `speedBonus`, `damageBonus`, `reviveHealth`, `reviveInvulnerableSeconds`, `projectileDamage`, `projectileSpeed`, `burst`, `burstSpacing`); metros en los datos y studs en el mundo con `Units.ToStuds`; `Mathf.RoundToInt`; índices desde 1.
- **No hacer commits** (el usuario hace los suyos). Nada de diseño ni efectos.
- Verificación con código: `bash scripts/verificar.sh` → "Todo bien." y en Studio (Edit) `return require(game.ServerStorage.Tests.RunTests:Clone())()` → `success = true`, `failedSuites = 0`.
- **Rojo:** al borrar un archivo `rojo serve` se cae (reiniciarlo y pedir al usuario Rojo > Connect); antes de cada Play comparar el `#Source` de los scripts tocados con el archivo en disco. El `require` de `execute_luau` no comparte caché con el juego: el estado se lee por atributos y el juego se maneja con sus RemoteEvents.
- Antes de cada Play, avisar y comprobar con `get_studio_state` que el usuario no esté probando.

## Puntos a vigilar en la revisión

1. **Todos los jugadores caídos o sin personaje:** los enemigos vuelven al portón, nadie dispara a `nil` y los proyectiles en vuelo no fallan. Test en la tarea 1 (`Choose` sin jugadores) y en la tarea 2 (`Hits` sin objetivos).
2. **El jefe muere mientras embiste o en medio de una ráfaga:** la rutina se corta sin error y sin seguir moviendo a un enemigo que ya no existe. Verificación en Play de la tarea 7.
3. **Resucitar con el golpe que lo mata siendo enorme** (más daño que la vida): se levanta una sola vez con `ReviveHealth`, no muere en el mismo golpe ni resucita dos veces. Verificación en Play de la tarea 7 (y `BossPhaseState.ReviveUsed` ya probado).
4. **Récord que no mejora:** no se pisa uno mejor guardado; con perfil sin cargar (`nil`) no falla. Test en la tarea 3.
5. **Reiniciar en medio del tiempo extra o con proyectiles en vuelo:** no quedan proyectiles, jefes ni tiempo extra corriendo. Verificación en Play de la tarea 9.

---

### Tarea 1: ChaseRules (a quién persigue)

**Archivos:** crear `src/Shared/Rules/ChaseRules.luau` (cabecera: `-- Traducido de ChooseTarget de Assets/Scripts/Gameplay/Enemies/EnemyAI.cs (Unity), para varios jugadores.`); test `tests/Rules/ChaseRules.spec.luau`.

**Interfaces:**
- Produce: `ChaseRules.new(): Chase` y `chase:Choose(dt: number, now: number, position: Vector3, gate: Vector3, players: { Vector3 }, def: { detectionRange: number, directionTolerance: number, chaseGiveUpTime: number, giveUpCooldown: number }): number?` → índice (desde 1) del jugador que persigue, o `nil` = va al portón. Todo en las mismas unidades (el que llama pasa `detectionRange` ya en studs). Solo cuenta el plano XZ.
- Regla: si `now < ignoreUntil` → `nil` (y reloj a 0). Candidatos: distancia ≤ `detectionRange` y `Dot(dirAlPortón, dirAlJugador) >= directionTolerance` (Unity: "detrás" si es menor). Se elige el más cercano. Con candidato: el reloj suma `dt`; si llega a `chaseGiveUpTime` → `ignoreUntil = now + giveUpCooldown`, reloj 0 y `nil`. Sin candidato: reloj 0 y `nil`.

- [ ] **Paso 1: tests que fallan** (def de prueba: detección 28, tolerancia 0, cansancio 5, espera 3; enemigo en (0,0,50), portón en (0,0,-100)): un jugador delante a 20 → `1`; a 30 → `nil`; detrás (0,0,60) → `nil`; dos delante a 20 y a 10 → el de 10; tras 5 s de persecución (`Choose(1, t, …)` cinco veces) → `nil` en la 5.ª y sigue `nil` hasta `now = 5 + 3`; a los 8 s vuelve a perseguir; sin jugadores (`{}`) → `nil` (**punto 1**).
- [ ] **Paso 2: ver que fallan en Studio.**
- [ ] **Paso 3: implementar.**
- [ ] **Paso 4: verificar.sh y la suite pasan.**

### Tarea 2: ProjectileMath

**Archivos:** crear `src/Shared/Rules/ProjectileMath.luau` (cabecera: `-- Traducido de Assets/Scripts/Gameplay/Enemies/EnemyProjectile.cs (Unity).`); test `tests/Rules/ProjectileMath.spec.luau`.

**Interfaces:**
- `ProjectileMath.Lifetime = 6` (s).
- `ProjectileMath.HitRadius(size: number): number` = `size * 0.5 + 0.1` (metros, como Unity).
- `ProjectileMath.Launch(origin: Vector3, aim: Vector3, targetVelocity: Vector3, speed: number): Vector3` → velocidad: apunta a `aim + velXZ(target) × (distancia(origin, aim) / speed)` (solo si `speed > 0.1`), normalizado × `speed`; con dirección cero devuelve `Vector3.zero`.
- `ProjectileMath.Hits(position: Vector3, radius: number, targetPoint: Vector3): boolean` → `(targetPoint - position).Magnitude <= radius` (el que llama pasa el punto más cercano del objetivo: el pecho del jugador o el punto más cercano de la caja del portón).
- `ProjectileMath.ClosestPointOnBox(point: Vector3, center: Vector3, size: Vector3): Vector3` (caja alineada; para el portón).
- [ ] **Paso 1: tests que fallan:** `HitRadius(0.4)` = 0.3; `Launch((0,0,0), (0,0,10), zero, 5)` = (0,0,5); con el objetivo moviéndose a (1,0,0) y velocidad 10: apunta a (2,0,10) → dirección normalizada de (2,0,10) × 10 (`toBeCloseTo` por componente); con `targetVelocity` que tiene Y, la Y se ignora; `Launch` con origen = objetivo → `Vector3.zero`; `Hits` a 0,29 de distancia con radio 0,3 → true y a 0,31 → false; `ClosestPointOnBox((0,0,10), (0,0,0), (4,4,4))` = (0,0,2) y un punto adentro se devuelve igual.
- [ ] **Paso 2: ver que fallan.** **Paso 3: implementar.** **Paso 4: verificar.sh y la suite.**

### Tarea 3: RunRecords (récords y desbloqueos)

**Archivos:** crear `src/Shared/Rules/RunRecords.luau` (nuevo, D61); test `tests/Rules/RunRecords.spec.luau`.

**Interfaces:**
- `RunRecords.MainBossDefeated(save: any?, zone: string): boolean` → escribe `save.zones.defeatedMainBoss[zone] = true` y `save.firstClears[zone] = true`; devuelve `true` si algo cambió; con `save == nil` devuelve `false`.
- `RunRecords.Finish(save: any?, mode: string, zone: string, overtimeSeconds: number, endlessRound: number): boolean` → `Normal`: `records.overtimeSeconds[zone] = max(guardado, floor(overtimeSeconds))`; `Endless`: `records.endlessRound[zone] = max(guardado, endlessRound)`; otros modos: nada. `true` solo si mejoró.
- Usa la forma de `ProfileTemplate.New(0)` (tablas `zones.defeatedMainBoss`, `firstClears`, `records.overtimeSeconds`, `records.endlessRound` ya existen; si faltan por un perfil raro, se crean).
- [ ] **Paso 1: tests que fallan** con `ProfileTemplate.New(0)` (requerirlo desde `ServerScriptService.Server.Save.ProfileTemplate`; si el test no puede ver Server, armar la tabla mínima en el test): primera vez → `true` y las dos marcas; segunda vez → `false`; Normal 75,6 s sobre nada → 75 y `true`; 60 sobre 75 → `false` y queda 75 (**punto 4**); Endless ronda 22 sobre 18 → 22; modo `Weekly` → `false`; `save = nil` → `false` sin error.
- [ ] **Paso 2: ver que fallan.** **Paso 3: implementar.** **Paso 4: verificar.sh y la suite.**

### Tarea 4: EnemyService con persecución, a distancia y ganchos de jefe

**Archivos:** modificar `src/Server/Enemies/EnemyService.luau`.

**Interfaces (además de las de la fase 3):**
- `EnemyService.Spawn(enemyId: string, healthScale: number, at: Vector2?): number` (`at` en studs XZ, para invocaciones; sin `at`, en la zona de aparición).
- `EnemyService.Spawned` (señal `(id, def)`), usada por `BossBrain`.
- `EnemyService.SetControlled(id, on: boolean)`: la IA no lo mueve ni ataca (embestida).
- `EnemyService.MoveForced(id, delta: Vector2)`: mueve en XZ si no entra en un obstáculo (`field:Distance ~= nil`).
- `EnemyService.Face`/dirección no hace falta (sin modelo).
- `EnemyService.Enrage(id, speedBonus, damageBonus)`: multiplica velocidad y daño (golpes y proyectiles) de forma permanente: `× (1 + bonus)`.
- `EnemyService.SetInvulnerable(id, seconds)`.
- `EnemyService.SetLethalHandler(fn: (id: number) -> number?)`: al llegar a 0, si `fn` devuelve una vida, el enemigo se levanta con ella en vez de morir (resucitar; lo registra `BossBrain`).
- `EnemyService.HealthFraction(id): number`, `EnemyService.SetState(id, text: string?)` (estado para el HUD/cliente, p. ej. "aviso" de la embestida: se publica en un atributo de `workspace` solo para el jefe, ver tarea 7).
- `EnemyService.Players(): { { Player: Player, Position: Vector3 } }` (jugadores de pie con personaje; lo usan `BossBrain` y `ProjectileService`).
- Persecución: cada enemigo tiene su `ChaseRules`; cada paso se llama `Choose` con los jugadores de pie (posición del `HumanoidRootPart`) y `detectionRange` en studs. Con objetivo jugador: si la distancia al borde (`- bodyRadius - 1`) ≤ `ToStuds(attackReach)`, se queda quieto; si no, paso directo hacia el jugador, y si ese paso cae en un obstáculo usa el campo de flujo. Con objetivo portón: como hoy.
- **A distancia (`def.ranged`):** se detiene cuando su objetivo (jugador perseguido o el portón: distancia a la caja del portón con `ProjectileMath.ClosestPointOnBox`) está a `ToStuds(attackReach)`; cada `damageInterval` llama a `ProjectileService.Launch` (tarea 5) con daño `damageToPlayer` o `damageToBase` (× enfurecer). Los de distancia **no** golpean cuerpo a cuerpo (regla de la fase 3) ni golpean el portón por contacto.
- Rendimiento: `Choose` es O(jugadores) por enemigo; no agregar nada O(n²) nuevo.
- [ ] **Paso 1: implementar.** **Paso 2: verificar.sh y la suite** (la prueba en Play va en la tarea 9).

### Tarea 5: ProjectileService y remotes

**Archivos:** crear `src/Server/Enemies/ProjectileService.luau`; modificar `src/Shared/Net/Remotes.luau` (nombres `"ProjectileLaunched"` y `"ProjectileGone"`, servidor → cliente).

**Interfaces:**
- `ProjectileService.Start(gate: BasePart)`.
- `ProjectileService.Launch(origin: Vector3, aim: Vector3, targetVelocity: Vector3, speedMeters: number, sizeMeters: number, damage: number, toGate: boolean, isBoss: boolean)`; todo en studs salvo velocidad y tamaño (en metros, se pasan a studs adentro).
- `ProjectileService.Clear()` (reiniciar: manda `ProjectileGone` de cada uno).
- Cada paso: avanza; si `toGate` y toca la caja del portón → `EnemyService.GateHit:Fire(damage)`; si no, toca a **cualquier jugador de pie** (punto: pecho = `HumanoidRootPart.Position`) → `PlayerLife.Damage(player, damage)`; al tocar o a los `Lifetime` s → se quita y `ProjectileGone:FireAllClients(id)`. Al lanzar: `ProjectileLaunched:FireAllClients(id, origin, velocity, radiusStuds, isBoss)`.
- [ ] **Paso 1: implementar; `EnemyService` lo usa para los de distancia.** **Paso 2: verificar.sh y la suite.**

### Tarea 6: (reservada) — se juntó con la 4 y la 5.

### Tarea 7: BossBrain (habilidades de jefe)

**Archivos:** crear `src/Server/Enemies/BossBrain.luau`; `Main.server` o `RoundService` llama a `BossBrain.Start()`.

**Interfaces:**
- Consume: `EnemyService.Spawned/SetControlled/MoveForced/Enrage/SetInvulnerable/SetLethalHandler/HealthFraction/Get/Spawn/Players`, `ProjectileService.Launch`, `PlayerLife.Damage`, `BossRules.IsActive/Triggered/ReviveHealth/ChargeTargetsPlayer`, `AbilityTimers`, `BossPhaseState`, `EnemyDefinition.IsBoss`.
- `BossBrain.Start()`, `BossBrain.Clear()`.
- Por cada enemigo con `def.abilities` no vacío al aparecer: `AbilityTimers.new(#abilities)` con `Schedule(i, now, interval * 0.5)` (como `Begin`). Cada paso, igual que `BossController.Update`: Enrage con `Triggered` + `TryFireOnce`; Revive se salta; si `busy` se salta; `IsActive` + `Due` → `Schedule(i, now, interval)` y ejecuta:
  - **Summon:** `summonCount` × `EnemyService.Spawn(summon, healthScale del jefe, en círculo de radio bodyRadius + ToStuds(2))`; `RoundService` las cuenta porque cuenta `EnemyService.Alive()`.
  - **Charge:** `busy`, `SetControlled(true)`, estado "aviso" `telegraphSeconds` (la dirección se recalcula cada paso: al jugador de pie más cercano si `ChargeTargetsPlayer(dist, ToStuds(chargeRange))`, si no al centro del portón), después `chargeSeconds` de `MoveForced(dir × ToStuds(chargeSpeed) × dt)` y daño `chargeDamage` **una vez por jugador** a menos de `bodyRadius + ToStuds(0.8)`. Termina: `SetControlled(false)`, `busy = false`. Si el jefe muere o se reinicia, se corta (**punto 2**).
  - **Shoot:** `burst` proyectiles cada `burstSpacing` al jugador de pie más cercano (`projectileSpeed`, tamaño 0,55 m como Unity por defecto, `projectileDamage`, `isBoss = true`); sin jugadores, no dispara.
  - **Revive** (por `SetLethalHandler`): si el jefe tiene una habilidad `Revive` y `BossPhaseState.ReviveUsed` es false → marca usada, `SetInvulnerable(reviveInvulnerableSeconds)` y devuelve `ReviveHealth(maxHealth, ability)` (**punto 3**).
- Atributos de `workspace` del jefe que apareció último: `JefeNombre` (`displayName`), `JefeVida`, `JefeVidaMax`, `JefeEstado` ("", "aviso", "embiste"); se borran (nil) al morir.
- [ ] **Paso 1: implementar.** **Paso 2: verificar.sh y la suite.**

### Tarea 8: RoundService con modos, tiempo extra, récords y desbloqueo

**Archivos:** modificar `src/Server/Round/RoundService.luau`.

**Interfaces / comportamiento:**
- Solo en Studio: `workspace.ModoDePrueba` ("Normal" o "Endless"; otro valor → Normal con aviso en consola), `workspace.ZonaDePrueba` (id de `Zones`), `workspace.RondaInicialDePrueba` (la partida empieza en esa ronda), leídos al empezar y al reiniciar.
- Zona bloqueada para algún jugador (`Zones.IsUnlocked(zona, perfil.zones.defeatedMainBoss)`) → se juega `Zones.Order[1]` con aviso en consola.
- Al limpiar una ronda cuyo `plan.IsMainBoss` era true (el jefe principal murió con la ronda): `RunRecords.MainBossDefeated` para cada jugador.
- **Normal:** al limpiar la ronda final ya no hay victoria: estado `Overtime`; cada `SpawnInterval` aparece el siguiente de la mezcla de la ronda 15 (repetida en ciclo) con vida `HealthScale(15) × RoundPlanner.OvertimeMultiplier(segundos)`, mientras haya menos de `GameModes.MaxEnemiesPerRound` vivos. Atributo `TiempoExtra` (segundos, entero).
- **Endless:** sin ronda final (`RoundPlanner` ya lo trata).
- Al caer el portón: `RunRecords.Finish(perfil, modo, zona, segundosDeTiempoExtra, ronda)` para cada jugador; `ProjectileService.Clear()` y `BossBrain.Clear()` al reiniciar (**punto 5**). Atributos `Modo` y `Zona` en `workspace`.
- `Victoria` desaparece (en Normal y Endless la partida termina solo al caer el portón); el HUD y `Restart` quedan con `GameOver`.
- [ ] **Paso 1: implementar.** **Paso 2: verificar.sh y la suite.**

### Tarea 9: cliente, prueba en Play y notas

**Archivos:** crear `src/Client/ProjectileRenderer.luau` (esfera provisional por `ProjectileLaunched`, avanza con la velocidad recibida, se quita con `ProjectileGone` o a los 6 s); modificar `src/Client/Main.client.luau` y `src/Client/UI/DebugHud.luau` (jefe, `TiempoExtra`, modo y zona; quitar `Victoria`); opcional: `HordeRenderer` tiñe de rojo el bloque del jefe con `JefeEstado = "aviso"` si es trivial. Notas: `../la primera nunca se olvida/notas/REGISTRO_DE_CAMBIOS.md`, `DECISIONES.md` (D67) y `docs/PLAN_MIGRACION_ROBLOX.md` (estado de la fase 4 y registro de sincronización).

- [ ] **Paso 1: `ProjectileRenderer` y el HUD; verificar.sh y la suite.**
- [ ] **Paso 2: comprobar la sincronización de Rojo y entrar en Play** (con `VidaPortonDePrueba` alto).
- [ ] **Paso 3: una prueba que responda las preguntas del punto 7 del diseño:** persecución y cansancio (jugador delante a < 8 m de un enemigo: lo sigue y a los 5 s lo deja); un Lanzador dispara y el proyectil daña al jugador; con `RondaInicialDePrueba = 5, 10, 15` aparece cada jefe y se ven sus habilidades en los atributos (`JefeEstado`, invocaciones en `EnemigosVivos`, `JefeVida` que vuelve a subir al resucitar el Tirador, enfurecer); tras la ronda 15 arranca `TiempoExtra`; al caer el portón el récord queda en el perfil (leer el atributo o el perfil con un `print` del servidor: la prueba puede leerlo por un atributo de depuración `RecordGuardado` si hace falta) y la zona siguiente desbloqueada; Endless pasa de la ronda 15; reiniciar en tiempo extra no deja proyectiles ni jefes (**punto 5**). Consola sin errores.
- [ ] **Paso 4: medir el servidor con 150 enemigos** (`EnemigosExtraDePrueba`).
- [ ] **Paso 5: salir de Play, limpiar los atributos de prueba (dejar `RangosDePrueba`) y anotar** en el registro, D67 y el plan lo hecho, lo medido y lo no verificado.
