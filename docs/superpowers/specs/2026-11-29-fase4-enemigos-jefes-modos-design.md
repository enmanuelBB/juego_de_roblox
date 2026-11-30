# Fase 4: enemigos, jefes y modos Normal y Endless (diseño)

**Fecha:** 2026-11-29 · **Estado:** propuesto, falta la aprobación del usuario
**Plan:** `../la primera nunca se olvida/docs/PLAN_MIGRACION_ROBLOX.md`, fase 4. Viene después de la fase 3 (D66).

## 1. Para qué

Que una partida de The Last Gate sea de verdad: enemigos con la IA de Unity (persiguen, se cansan, disparan), los
jefes y minijefes con sus habilidades, y los modos **Normal** (15 rondas + tiempo extra) y **Endless** completos, con
el desbloqueo de zonas y el récord guardado. Sigue sin diseño ni efectos: todo es del servidor, y el cliente dibuja lo
mínimo (bloques, esferas, texto).

## 2. Objetivos

1. **IA de los enemigos como `EnemyAI.cs`:** van al portón; persiguen a un jugador si está dentro de `detectionRange` y **delante** (`directionTolerance`); si lo persiguen más de `chaseGiveUpTime` lo ignoran `giveUpCooldown` (anti-kiting); golpean al jugador al alcance aunque vayan al portón (D11, ya hecho); se detienen al llegar a su objetivo.
2. **Enemigos a distancia (Lanzador `enemy_shooter`, jefe Tirador):** se detienen a `attackReach` de su objetivo y disparan un **proyectil** (`projectileSpeed`, `projectileSize`, daño `damageToPlayer` o `damageToBase`) cada `damageInterval`.
3. **Jefes y minijefes como `BossController.cs`:** las 5 habilidades (embestida, invocar, enfurecer, resucitar, disparar) con sus ventanas de vida (`BossRules`, `AbilityTimers`, `BossPhaseState`, ya traducidos), inmunes a lo que Unity los hace inmunes. Su vida se publica para el HUD.
4. **Modo Normal completo:** 15 rondas; al vencer al jefe principal (ronda 15) empieza el **tiempo extra**; el récord de segundos aguantados se guarda en el perfil; vencer al jefe principal **desbloquea la zona siguiente**.
5. **Modo Endless:** rondas sin fin (`RoundPlanner` ya lo soporta: crecimiento ×1,10 y jefes cada 15 rondas); el récord de rondas se guarda en el perfil.
6. Las tres zonas jugables (`zona_vampiro`, `zona_maga`, `zona_espadachin`), con su multiplicador de vida y sus jefes provisionales (D61).

## 3. Fuera de esta fase (a propósito)

- Modos Semanal, Expedición y Diario (falta decidir la lista de mejoras de 3, las condiciones y las recompensas): opción A del usuario.
- Rankings globales (`OrderedDataStore`): el récord queda en el perfil; la tabla compartida va con los rankings.
- Lobby, selección de personaje, matchmaking: el modo y la zona se eligen con atributos de prueba en Studio.
- Efectos de estado que usan Guts y Frieren (aturdir, ralentizar, empujar, quemadura, veneno, Marca de maná): van con esos personajes en la fase 5. Los jefes ya se marcan como inmunes donde corresponde para que la fase 5 solo tenga que respetarlo.
- Oro, XP y recompensas por matar (fase 6).
- Cualquier efecto visual o sonido. **Anti-objetivo:** gastar tiempo en el aspecto de los proyectiles o de la embestida.

## 4. Restricciones

- Las mismas de la fase 3 (`CLAUDE.md` del repo): código solo por archivos; `Shared/` puro y `--!strict`; números de `GameData` (`GameData.Enemy(id)`, campos de `abilities` de cada jefe); metros en los datos y studs en el mundo (`Units.ToStuds`); `Mathf.RoundToInt`.
- Los enemigos siguen siendo posiciones en el servidor (sin `Humanoid` ni piezas). Rendimiento de referencia: 150 enemigos a 2,6 ms por paso (fase 3). La IA nueva no debería pasar de ~4 ms con 150.
- 1 a 4 jugadores. Los caídos no cuentan como objetivo.
- **El guardado cambia** (récords y desbloqueos): usar los campos que ya existen en el perfil (`zones.defeatedMainBoss`, `records.overtimeSeconds`, `records.endlessRound`, `firstClears`). Si hace falta un campo nuevo, se sube la versión del perfil con su migración (docs/GUARDADO.md).

## 5. Enfoques considerados para los proyectiles

| Opción | Cómo | A favor | En contra |
|---|---|---|---|
| **1. El servidor los calcula y avisa una vez** (**elegida por el usuario**) | Al disparar, el servidor manda un mensaje con id, origen, velocidad y tamaño; cada cliente lo mueve con la misma cuenta; el servidor decide el impacto y avisa cuando desaparece | Casi no usa red; fluido; autoridad en el servidor | Con lag el cliente lo ve ~100 ms atrasado |
| 2. Piezas de verdad movidas por el servidor | Roblox las replica solo | Lo más simple | A saltos con lag; mucha red con muchos proyectiles |
| 3. En el paquete de la horda | Reusa `HordeSnapshot` | Nada nuevo en la red | 15 Hz con el mismo retraso; paquetes más grandes |

## 6. Diseño

### 6.1 IA de movimiento (en `EnemyService`)

- **Objetivo:** cada enemigo decide su destino como `ChooseTarget` de Unity, pero entre **todos los jugadores de pie**: el más cercano que esté dentro de `detectionRange` y delante (producto escalar entre la dirección al portón y la dirección al jugador ≥ `directionTolerance`). El reloj de cansancio (`chaseGiveUpTime`, `giveUpCooldown`) es por enemigo, como en Unity. Si no hay jugador elegible, va al portón.
- **Cómo se mueve:** hacia el portón, por el campo de flujo (como hoy). Hacia un jugador, directo hacia él (en campo abierto alcanza), y si el paso directo cae en un obstáculo, sigue el campo de flujo ese paso. Se detiene al quedar a `attackReach` del borde de su objetivo.
- Lo que conviene probar sin Roblox va a una regla pura con tests: **`Rules/ChaseRules`** (elegir objetivo y el reloj de cansancio), traducida de `ChooseTarget` con números de Unity.
- Golpes cuerpo a cuerpo: como en la fase 3 (D11). **Enfurecer** multiplica velocidad y daño (`Enrage` de Unity).

### 6.2 Proyectiles

- **`Rules/ProjectileMath`** (pura, con tests): apuntar con adelanto (`AimPoint` + velocidad del objetivo × distancia / velocidad, como `EnemyProjectile.Launch`), avanzar la posición, y si toca (distancia al objetivo ≤ radio del proyectil + radio del objetivo). Vida máxima 6 s (`Lifetime` de Unity).
- **`Server/Enemies/ProjectileService`:** lista de proyectiles (id, posición, velocidad, daño, radio, objetivo: jugador o portón). Cada paso los mueve y comprueba el impacto contra **cualquier jugador de pie** (no solo el apuntado: en Unity el único jugador era el objetivo) y contra el portón. Daño al jugador por `PlayerLife.Damage` (la niebla lo hace invulnerable), al portón por la misma vía que los golpes.
- **Red:** un `RemoteEvent` `ProjectileLaunched(id, origen, velocidad, tamaño, esJefe)` al lanzar y `ProjectileGone(id)` al impactar o vencer. El cliente (`Client/ProjectileRenderer`) dibuja una esfera provisional que avanza con la misma cuenta y la quita con `Gone` (o a los 6 s).

### 6.3 Jefes (`Server/Enemies/BossBrain`)

Uno por jefe vivo, como `BossController`, con los datos de `def.abilities` y las reglas ya traducidas:
- **Invocar:** `summonCount` enemigos `summon` en círculo alrededor del jefe, con la misma escala de vida; **cuentan para cerrar la ronda**.
- **Embestida:** se detiene `telegraphSeconds` apuntando (al jugador de pie más cercano si está a `chargeRange`, si no al portón), después avanza en línea recta `chargeSeconds` a `chargeSpeed` y daña una vez `chargeDamage` a cada jugador que atropelle. Mientras tanto la IA normal no lo mueve. El aviso se publica en un atributo de estado del jefe (el cliente puede teñir el bloque: provisional).
- **Disparar:** ráfagas de `burst` proyectiles cada `burstSpacing` al jugador más cercano (proyectil de jefe).
- **Enfurecer:** al cruzar su umbral, una sola vez, velocidad y daño permanentes.
- **Resucitar:** cuando la vida llega a 0 y le queda una resurrección, se levanta con `BossRules.ReviveHealth` (y la invulnerabilidad que traiga el dato) en vez de morir.
- **Barra de vida:** atributos en `workspace`: `JefeNombre`, `JefeVida`, `JefeVidaMax` (vacíos sin jefe). Con más de un jefe a la vez (invocaciones no son jefes), se muestra el último que apareció.

### 6.4 Modos, zonas y récords (`RoundService`)

- El modo y la zona salen de `RoundService.Mode`/`Zone`; **solo en Studio**, `workspace.ModoDePrueba` y `workspace.ZonaDePrueba` los reemplazan al empezar o reiniciar la partida. Una zona bloqueada para algún jugador de la partida (`Zones.IsUnlocked` con su perfil) no se puede jugar: se juega la primera zona y se avisa en la consola (sin lobby no hay dónde elegir).
- **Normal:** al limpiar la ronda 15 (jefe principal muerto) **no** hay victoria: empieza el **tiempo extra**. Salen enemigos sin parar con la mezcla de la ronda 15 (`Interleave` de sus grupos, repetida), al ritmo de su `SpawnInterval`, con vida `HealthScale(ronda 15) × RoundPlanner.OvertimeMultiplier(segundos)` (+25% cada 15 s), respetando el tope de enemigos vivos de la partida. Dura hasta que cae el portón. Atributo `TiempoExtra` (segundos).
- **Endless:** rondas sin fin con `RoundPlanner` (jefes cada 15 rondas).
- **Al vencer al jefe principal** (Normal y Endless, el de la ronda 15 de la zona): para cada jugador de la partida, `zones.defeatedMainBoss[zona] = true` y `firstClears[zona] = true` en su perfil (desbloquea la siguiente, `Zones.IsUnlocked`).
- **Récords al terminar** (cae el portón): Normal → `records.overtimeSeconds[zona]` = máximo entre el guardado y los segundos de tiempo extra; Endless → `records.endlessRound[zona]` = máximo entre el guardado y la última ronda alcanzada. Solo se escribe si mejora.
- Un modo que no está en esta fase (Semanal, Expedición, Diario) elegido por atributo: se juega como Normal y se avisa en la consola.

### 6.5 Cliente

- `ProjectileRenderer` (6.2) y el HUD de texto suma: barra del jefe (`JefeNombre JefeVida / JefeVidaMax`), `TiempoExtra`, modo y zona.
- La embestida y el aviso se ven solo como el atributo de estado del jefe en el HUD (y, si es trivial, el bloque del jefe en rojo). Nada más.

## 7. Cómo se verifica

- Tests de Jest de las reglas nuevas (`ChaseRules`, `ProjectileMath`) y de lo que se pueda separar de los récords y desbloqueos (una función pura que, dado el perfil, el modo, la zona y el resultado, devuelve qué escribir), primero el test. Los tests de `BossRules` ya existen.
- Una prueba en Play que responda: ¿los enemigos persiguen y se cansan? ¿el Lanzador dispara y el proyectil pega o se esquiva? ¿cada jefe usa sus habilidades (invocar, embestida, disparar, enfurecer, resucitar)? ¿el tiempo extra arranca tras la ronda 15 y el récord se guarda? ¿vencer al jefe principal desbloquea la zona siguiente? ¿Endless pasa de la ronda 15? Con atributos de prueba para llegar rápido a cada caso (ronda inicial de prueba, por ejemplo `RondaInicialDePrueba`).
- Medir el servidor con 150 enemigos con la IA nueva.
- El input real y cómo se siente lo prueba el usuario.

## 8. Lo que queda a criterio del constructor

- El reparto exacto en módulos y si `ChaseRules` y `ProjectileMath` se juntan con otras reglas.
- Cómo se dibuja el proyectil y el aviso de la embestida (lo más simple).
- Los nombres de los atributos de prueba y del HUD.
- El tope de proyectiles vivos, si hace falta por rendimiento.

## 9. Decisiones de esta conversación

- 2026-11-29: el usuario eligió la **opción A** (enemigos y jefes completos + Normal entero + Endless; los otros modos y los rankings después) y la **opción 1** para los proyectiles.
- Decisiones de Claude, a corregir si no sirven: persiguen al jugador de pie más cercano que esté delante; la embestida apunta al jugador más cercano dentro de su alcance, si no al portón; el tiempo extra repite la mezcla de la ronda 15 con +25% de vida cada 15 s hasta que cae el portón, y el récord se guarda en el perfil; vencer al jefe principal desbloquea la zona siguiente para todos los de la partida; modo y zona por atributos de prueba mientras no haya lobby.
