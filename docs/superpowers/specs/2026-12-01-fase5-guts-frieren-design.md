# Fase 5: Guts y Frieren (diseño)

**Fecha:** 2026-12-01 · **Estado:** propuesto, falta la aprobación del usuario
**Plan:** `../la primera nunca se olvida/docs/PLAN_MIGRACION_ROBLOX.md`, fase 5. Viene después de las fases 3 y 4 (D66, D67).
**Decisiones de cooperativo ya tomadas:** D68 de `notas/DECISIONES.md` del repo de Unity.

## 1. Para qué

Que se pueda jugar una partida entera con **Guts** o con **Frieren**, igual que hoy con Alucard, y que en un grupo
cada jugador lleve el personaje que eligió. Los tres personajes cubren roles distintos en el cooperativo (sección 11.1
del plan): Alucard, el daño a un objetivo; Frieren, el control de la horda; Guts, la primera línea. Esta fase da a
Guts y a Frieren su kit base con las reglas y los números de Unity. Sigue sin diseño ni efectos: líneas, bloques y
texto.

## 2. Objetivos

1. **Elegir el personaje:** el servidor usa el `selectedCharacter` del perfil, validando que el jugador lo tenga. La
   tecla provisional **C** pasa al siguiente personaje, solo antes de la partida o en el Game Over (D68). La vida
   máxima y la velocidad salen del personaje (Guts 150 de vida y 4,5 m/s; los otros, 100 y 5).
2. **Guts completo (kit base):**
   - **Espada (clic, mantener repite):** golpe en cono (`MeleeCone`) con alcance `range` y apertura `arcDegrees`. El daño cae `hitDelay` segundos después del clic. Cada enemigo tira su dado de aturdimiento (`StunChanceAt`, `stunSeconds`). Carga la **Furia** (`FuryMeter.GainForHits`). Con la Furia llena el golpe sale potenciado (×`furyDamageMultiplier` y aturdimiento seguro) y gasta la barra. Un golpe que no toca a nadie no carga ni gasta Furia.
   - **Q Llamarada:** cono de fuego (`range`, `coneDegrees`) con daño inicial y **quemadura** (`FlameDamageFor`, `BurnTickDamageFor`, `BurnSecondsAt`, `burnTickSeconds`). Gasta la Furia llena (×2) solo si toca a alguien. Si no toca a nadie, igual entra en enfriamiento.
   - **E Embestida:** dash de `dashDistance` en `dashSeconds`, hacia donde se mueve el jugador o, si está quieto, hacia la mira (`DashRules.Direction`). Queda invulnerable durante el dash, al levantarse (`riseSeconds`) y en la salva. Al levantarse dispara 1 vez al enemigo vivo más cercano dentro de `shotRange` (`TargetPicker.PlanShots`) con `SwordScaledDamageFor`. La Furia llena potencia la salva y se gasta.
   - **F Armadura:** interruptor. Al ponérsela: rugido que aturde en `roarRadius` (los jefes son inmunes), más daño (`BerserkDamageAt`), golpes más rápidos (`cadenceMultiplier`), más Furia por golpe (`furyGainMultiplier`), espadazo de 360° (`swingArcDegrees`) y menos daño recibido (`damageTakenMultiplier`). Drena vida (`BerserkDrain`, `BerserkDrainAt`) sin matarlo: se apaga sola al llegar a 1. Se apaga a mano volviendo a pulsar F, aunque haya enfriamiento. **El enfriamiento empieza al apagarla.**
   - **Almas:** al morir un enemigo queda un alma si hay al menos un Guts en la partida. Solo un Guts puede recogerla (D68). Cura `SoulRules.HealAmount` (con `soulHealFraction`, `soulBossMultiplier` y la vida máxima de quien la recoge). Dura `soulLifetime` y se recoge a `soulPickupRadius`.
3. **Frieren completa (kit base):**
   - **Maná** (`ManaPool`) con `manaMax` y regeneración `ManaRegenAt(staff, 0)`.
   - **Disparo básico (clic derecho, mantener repite):** un rayo rápido que pega al primer enemigo, igual que la bala de Alucard (`fireRate`, `damage`, `range`). No gasta maná.
   - **Zoltraak (clic izquierdo, mantener carga, soltar dispara):** la carga dura `zoltraakChargeSeconds` (`ZoltraakCharge`). Al soltar cae una explosión en el punto del suelo apuntado (alcance `zoltraakRange`), con daño `ZoltraakDamageAt(staff, 0, carga)` y radio `ZoltraakRadiusAt(staff, carga)`. Después hay una pausa de `zoltraakPause`. El costo de maná sale de `zoltraakManaCost` (hoy 0) y se cobra al soltar.
   - **Q Rayo de maná:** tras `castSeconds` de gesto, un rayo recto desde Frieren hacia la mira (`BeamAim.Direction`) que atraviesa a todos los enemigos de su grosor (`abilityBeamRadius`) hasta `abilityRange` o hasta la primera pared. Daño `AbilityDamageAt(staff, 0)` y costo `abilityManaCost`. **Su enfriamiento sale del bastón** (`AbilityCooldownAt(staff, 0)`), no del rango (como `CooldownFor` de Unity).
   - **E Campo de flores:** se coloca en dos pasos (pulsar E abre el círculo que sigue la mira; clic izquierdo o E confirman, clic derecho cancela). El maná y el enfriamiento se cobran al confirmar. El campo se clampa a `fieldPlaceRange` (`FlowerFieldRules.ClampPoint`) y dura `DurationAt(rank)`. Cada `fieldTickSeconds` **cura a todos los jugadores que estén dentro** (D68; `HealOverTime` por jugador con `fieldHealFractionPerSecond`) y ralentiza a los enemigos dentro (`fieldSlowFraction` durante 2 ticks). No hace daño.
   - **F Pulso de maná:** tras `castSeconds`, gasta `manaCost`. Aturde una vez a los enemigos en `radius` (`pulseStunSeconds`; los jefes son inmunes). Mientras dura (`DurationAt(rank)`), cada 0,25 s ralentiza a los del radio alrededor de Frieren (`pulseSlowFraction` durante 0,5 s). El Zoltraak sale sin carga y sin maná, uno por clic, con pausa `zoltraakInstantPause`. La Q y la E se recargan ×`pulseCooldownBoost` (`AbilityCharges:SpeedUp`).
4. **Efectos de estado en los enemigos** (`EnemyService`), como `EnemyAI.cs`:
   - **Aturdir** (`StunRules.StunTimer`): quieto y sin atacar. Los jefes son inmunes (`EnemyDefinition` de nivel jefe, como `IsBoss` de Unity).
   - **Ralentizar** (`SlowRules`): solo la reemplaza otra igual o más fuerte; la velocidad queda × (1 − fracción) entre 0,1 y 1.
   - **Quemar** (`BurnState`): ticks de daño; se conserva el mayor daño por tick.
5. **Alucard pasa a ser un kit más**, sin cambiar lo que hace. Su código actual sale de `PlayerCombat` a `Kits/Alucard`.

## 3. Fuera de esta fase (a propósito)

- **Los efectos de los árboles** de Guts (27) y de Frieren (31), que van con la ventana del árbol en la fase 6, como con Alucard (D66). Con ellos quedan fuera el veneno (Flores venenosas), la Marca de maná, el empuje (Dragonslayer pesado), Suelo ardiente, Propagación, Lluvia de Zoltraak, Sobrecarga, Eco, Escarcha, Remolino, Impulso, Conmoción y el resto de los bonos de `TreeBonuses`.
- **La levitación de Frieren** (`PlayerHover`): es solo visual y va con los modelos (fase 7).
- **Las mejoras de arma con oro** (fase 6): las armas quedan en nivel 0, como la pistola.
- **La pantalla de selección de personaje** (fase 6): por ahora la tecla C.
- **Validar el movimiento del jugador** (velocidad o teletransporte): la embestida la mueve el cliente, como todo el movimiento hoy.
- **Los números de daño y cualquier efecto visual o sonido.** **Anti-objetivo:** gastar tiempo en cómo se ven la llamarada, el Zoltraak o el campo.
- **Que los demás jugadores vean los efectos instantáneos** (rayos, conos, explosiones): cada cliente dibuja solo los suyos. Las almas y el campo de flores sí los ven todos.

## 4. Restricciones

- Las de las fases 3 y 4 (`CLAUDE.md` del repo): el código va solo por archivos; `Shared/` es puro y `--!strict`; los números vienen de `GameData` (`GameData.Character("guts")`, `Weapon("Espada")`, `Weapon("Baston")`, `Ability(...)`); los datos están en metros y el mundo en studs (`Units.ToStuds`); se redondea con `Mathf.RoundToInt`.
- **El servidor decide todo lo que vale algo:** daño, a quién le da un área, maná, Furia, enfriamientos, invulnerabilidad y curación. El cliente solo pide y manda hacia dónde apunta.
- Los ataques de área **los calcula el servidor** desde la dirección o el punto apuntado que manda el cliente, validados: vectores finitos, el punto a no más del alcance (+4 studs de margen) desde la cabeza que conoce el servidor, y un raycast contra `workspace.Blockout` para las paredes. El cliente nunca dice a quién le dio un área. El disparo básico de Frieren sí usa la validación de Alucard (`HitValidation`).
- **Rendimiento:** con 150 enemigos el servidor hoy tarda 2,6-5 ms por paso. Los efectos de estado se miran en el mismo bucle de `EnemyService`, sin bucles nuevos por enemigo. Las áreas recorren la lista una vez (`InRadius` o similar).
- **El guardado no cambia de forma:** `selectedCharacter` y `characters[id]` ya existen en el perfil.
- 1 a 4 jugadores, con cualquier mezcla de personajes y repetidos permitidos (D68).

## 5. Enfoques considerados

| Opción | Cómo | A favor | En contra |
|---|---|---|---|
| **1. Un kit por personaje (elegida por el usuario)** | `PlayerCombat` queda con lo común y cada personaje es un módulo `Kits/<Nombre>` con la misma interfaz | El estado compartido de cada personaje (la Furia entre espada y habilidades, el maná entre bastón y habilidades, la niebla que bloquea el disparo) queda en un solo lugar; agregar un personaje es agregar un archivo | Algo de código repetido entre kits (se saca a ayudas comunes) |
| 2. Un módulo por habilidad | `Abilities/Llamarada.luau`... como sugería la sección 6.3 del plan | Más fino; cada habilidad se prueba sola | La Furia, el maná y los bloqueos tendrían que pasarse entre archivos; mucha conexión |
| 3. Ramas en `PlayerCombat` | Un `if` por personaje en cada función | Rápido de empezar | Pasaría de 1.500 líneas; descartada |

## 6. Diseño

### 6.1 Servidor: `PlayerCombat` y los kits

- **`Server/Combat/PlayerCombat.luau`** (lo común):
  - Conecta los remotes y aplica los topes de peticiones (`RateLimiter`).
  - Valida los tipos y comprueba que se pueda actuar (partida empezada y jugador no caído).
  - Lee el personaje del perfil y crea su kit. También atiende el cambio de personaje.
  - Al reiniciar la partida, rehace los kits.
  - En cada `Heartbeat` llama a `kit:Step(t)`.
  - Publica `Personaje` en los atributos del jugador.
  - Las ayudas de validación (`validTarget`, cabeza y raíz del jugador, raycast contra el mapa, validar un punto apuntado) pasan a un módulo **`Server/Combat/Aim.luau`** que usan los kits.
- **`Server/Combat/Kits/{Alucard,Guts,Frieren}.luau`**, todos con la misma interfaz:

  ```luau
  Kit.new(player, ranks, ctx) -> kit
  kit:Fire(t, origin, direction, enemyId?)              -- clic principal (pistola, espada, disparo básico)
  kit:Charge(t, phase, origin?, direction?, point?)     -- solo Frieren: "begin" | "release" | "cancel" (Zoltraak)
  kit:Cast(t, slot, origin?, direction?, target?)       -- Q/E/F; target = enemyId (Alucard) o punto (Frieren)
  kit:Reload(t)                                          -- solo Alucard
  kit:Step(t, dt)                                        -- relojes: maná, quemaduras propias, armadura, campo, pulso...
  kit:Publish(t)                                         -- atributos para el HUD
  kit:Stop(reason)                                       -- "reset" | "switch" | "downed": corta lo que esté en curso
  kit:CanFire(t): boolean                                -- p. ej. falso en la niebla de Alucard
  ```
  `ctx` trae lo común: `Aim`, `EnemyService`, `PlayerLife`, `Souls`, `now` y el tope de peticiones. Las piezas
  grandes, si un kit pasa de ~400 líneas, se separan al lado (`Kits/FlowerField.luau`, `Kits/GutsDash.luau`).
- **Cuando cae el jugador** (`PlayerLife` avisa), `kit:Stop("downed")`:
  - Se cortan la carga del Zoltraak, los lanzamientos pendientes, la embestida y la armadura.
  - **La armadura empieza su enfriamiento** (decisión de Claude: en Unity morir terminaba la partida y no había caso; así, caer no sirve para reiniciarla).
  - El campo de flores y el pulso siguen su curso.
- **Rangos:** `ranksOf` sale de `PlayerCombat` y queda común (perfil del personaje + `workspace.RangosDePrueba` en Studio). `MultiplicadorDanoDePrueba` multiplica el daño del arma en los tres kits.

### 6.2 Remotes (`Shared/Net/Remotes`)

| Remote | Argumentos | Quién lo usa |
|---|---|---|
| `Fire` (ya existe) | origen, dirección, enemyId? | Pistola de Alucard; espada de Guts (sin enemyId: el servidor usa la dirección horizontal); disparo básico de Frieren |
| `Reload` (ya existe) | — | Alucard |
| `CastAbility` (ya existe) | slot, origen?, dirección?, objetivo? | Q/E/F. Objetivo: enemyId (Disparo pesado) o un punto `Vector3` (campo de flores al confirmar) |
| `Charge` (nuevo) | fase, origen?, dirección?, punto? | Zoltraak: `"begin"` al apretar, `"release"` al soltar (con el punto apuntado), `"cancel"` |
| `SelectCharacter` (nuevo) | id | Tecla C. Valida que el id exista, que el jugador lo tenga y que la partida no haya empezado o esté en Game Over. Guarda `selectedCharacter` en el perfil |

- **La carga del Zoltraak la mide el servidor:** `begin` anota la hora del servidor; `release` calcula la fracción con `ZoltraakCharge` desde esa hora. El retraso de la red afecta igual a los dos mensajes, así que se compensa solo. Una carga sin `release` se corta a los 10 s.
- **Gestos de Frieren (`castSeconds` de la Q y la F):** el servidor programa el efecto para `t + castSeconds` con la dirección que llegó en la petición. Si al llegar el momento ya no hay maná, el jugador cayó o la partida terminó, no sale y no gasta nada (como `TickPendingCast`). Mientras hay uno pendiente no se lanza otro.
- **Golpe de espada:** el servidor programa el daño para `t + hitDelay` y usa la posición de la raíz de Guts en ese momento, con la dirección de la petición. La cadencia la controla el servidor (`FireRateAt(sword, 0)` × `cadenceMultiplier` de la armadura, con el margen `FireTolerance`).

### 6.3 Embestida (cliente mueve, servidor decide)

1. El cliente calcula la dirección (`DashRules.Direction` con el movimiento y la mira), pide `CastAbility(2, origen, dirección)` y empuja al personaje `dashDistance` en `dashSeconds`, con una velocidad lineal sobre la raíz.
2. El servidor gasta la carga y marca invulnerable por `dashSeconds + riseSeconds + salva`. Al terminar el dash y el levantarse, dispara la salva desde la posición que conoce del personaje.
3. Si la salva no encuentra a nadie, no gasta Furia.

Los enemigos no chocan con el jugador en Roblox (no son piezas), así que "atraviesa enemigos" no necesita nada.

### 6.4 Almas (`Server/Combat/Souls.luau`)

- Escucha `EnemyService.Died`. Si hay algún Guts de pie en la partida, crea un alma en la posición del enemigo: una esfera anclada y sin colisión en `workspace.Almas`, que la replicación de Roblox hace visible para todos. Las de jefe son más grandes.
- En cada paso, para cada Guts de pie, recoge las almas a `soulPickupRadius` de su raíz: lo cura con `SoulRules.HealAmount` calculado con su propia vida máxima y el alma desaparece. Si un alma queda al alcance de dos Guts, se la lleva el más cercano.
- Caducan a los `soulLifetime` segundos. Se borran todas al reiniciar la partida y al cambiar a ningún Guts.
- El vaivén lo hace el cliente, si se hace (opcional).
- Hoy `EnemyService.Died` da `(id, def)`. Se le agrega la posición del muerto como tercer argumento, y "jefe" sale de `def`. Los que ya la escuchan (`RoundService`, `BossBrain`) no cambian.

### 6.5 `EnemyService`: efectos de estado

API nueva, en studs y segundos del servidor:

```luau
EnemyService.Stun(id, seconds)                         -- ignora jefes y muertos
EnemyService.IsStunned(id): boolean
EnemyService.Slow(id, fraction, seconds)               -- SlowRules
EnemyService.Burn(id, seconds, damagePerTick, tickSeconds)
EnemyService.InCone(origin, forward, range, arcDegrees): { number }   -- MeleeCone con BodyRadius
EnemyService.AlongBeam(origin, direction, length, radius): { number } -- de más cerca a más lejos
EnemyService.IsBoss(id): boolean
```

- En el paso de cada enemigo: aturdido → no se mueve ni ataca (ni al portón, ni al jugador, ni dispara); la velocidad × el multiplicador de la ralentización (que se multiplica con el de enfurecer de los jefes); la quemadura avanza con `BurnState:Advance(dt)` y aplica sus ticks con el daño normal (dentro de la lista, con el cuidado que ya tiene el sangrado para las muertes).
- Los jefes controlados por `BossBrain` (embestida, etc.) ignoran la ralentización mientras están controlados, como un `NavMeshAgent` apagado en Unity.
- El tinte de "quemado" / "aturdido" en el cliente: un byte de estado en el paquete de la horda **solo si cabe sin agrandar el paquete**. Si no cabe, queda para la fase 7 (decisión del constructor, ver la sección 8).

### 6.6 `PlayerLife`

- Lee el personaje de cada jugador (no más `PlayerLife.CharacterId` fijo) para `maxHealth` y `moveSpeed`. Al cambiar de personaje se rehace la vida llena.
- Agrega `SetDamageTakenMultiplier(player, m)` (armadura) y `Drain(player, amount)`. `Drain` quita vida sin bajar de 1 y no marca "recibió daño". **Ignora la invulnerabilidad**, como `Health.Drain` de Unity: el drenaje de la armadura sigue durante la embestida.
- La invulnerabilidad pasa a ser un **contador o un conjunto de fuentes** (niebla, embestida), para que una no apague a la otra.

### 6.7 Cliente

- **`Client/Aim.luau`:** la mira que hoy vive en `Combat.luau` (rayo desde el centro de la pantalla, cabeza como origen, enemigo apuntado), más `GroundPoint(range)` (el punto del suelo apuntado, como `AimGroundPoint`).
- **`Client/Kits/{Alucard,Guts,Frieren}.luau`**, con lo que hoy hace `Combat.luau` para Alucard. `Combat.luau` elige el kit según el atributo `Personaje` del jugador y lo cambia cuando cambia.
- **`Input`:** agrega las señales `Released(action)` y la acción **`Aim`** (clic derecho, L2 en el mando; botón táctil "Básico") para el disparo de Frieren y para cancelar el campo. La acción **`SwitchCharacter`** va en la C (sin botón táctil: es provisional). Mantener `Fire` o `Aim` repite al ritmo del arma en el cliente; el servidor vuelve a validar la cadencia.
- **Dibujo provisional:** cada cliente dibuja sus propios efectos al instante (`Debris`):
  - una cuña de piezas semitransparentes para el cono de la espada y de la llamarada;
  - líneas para el rayo, el disparo básico y la salva de la embestida;
  - una esfera para el Zoltraak;
  - el anillo del campo mientras se coloca.
  
  El campo ya puesto lo crea el servidor (disco en `workspace.Efectos`) para que lo vean todos.
- **HUD de texto (`DebugHud`):** Personaje, Furia (Guts), Maná y carga del Zoltraak (Frieren), Armadura, Pulso, y los `ListoEn` de Q/E/F como ya hace con Alucard.

### 6.8 Atributos del jugador (servidor → cliente)

- **Comunes:** `Personaje`, `Rango1..3`, `ListoEn1..3`, `Vida`, `VidaMax`, `Caido`, `ImpactosRechazados`.
- **Alucard:** los de siempre.
- **Guts:** `Furia`, `FuriaMax`, `Armadura` (bool), `Embistiendo` (bool).
- **Frieren:** `Mana` (entero, solo cuando cambia el entero), `ManaMax`, `CargandoDesde` (hora del servidor o 0), `Pulso` (bool), `Campo` (bool).

## 7. Cómo se verifica

1. **Tests primero** (Jest, `tests/`): de lo puro que se agrega en `Shared/Rules`, con los números de Unity:
   - selección en cono y a lo largo de un rayo, con radio de cuerpo y orden por distancia, si se sacan a reglas puras;
   - la cuenta de daño potenciado de la Furia y la armadura (como `AlucardKit`: un `GutsKit` y un `FrierenKit` en `Shared/Rules` con lo que se pueda separar de los kits del servidor);
   - la fracción de carga desde dos horas.
   
   Los tests de Unity de `FlameBurst`, `ManaBeam`, `PiercingBeam`, `GutsDash`, `BerserkArmor`, `FlowerField` y `ManaPulse` en `Assets/Tests/EditMode` se traducen donde prueban reglas (no los que dependen de escenas).
2. `bash scripts/verificar.sh` y la suite completa en Studio (`RunTests`), mirando `failedSuites`.
3. **Prueba en Play** (con permiso del usuario, una sola sesión con preguntas concretas):
   - cambiar con C entre los tres;
   - con Guts: matar con la espada y ver la Furia, el aturdimiento, la llamarada que quema, la embestida invulnerable con su disparo, la armadura que drena hasta 1 y se apaga, y las almas que curan;
   - con Frieren: el maná, el Zoltraak cargado contra uno sin cargar, el rayo que atraviesa y se detiene en la pared, el campo que frena y cura, y el pulso que aturde y hace instantáneo el Zoltraak;
   - con Alucard: que todo siga igual;
   - el tiempo por paso del servidor con 150 enemigos y efectos de estado (`HordaServidorMs`).
4. Lo que no se puede probar solo: la sensación con mando y táctil, y dos jugadores reales (con el servidor local de Studio de 2 jugadores, si el usuario quiere).

## 8. Lo que queda a criterio del constructor

- Si las ayudas de selección (cono, rayo) viven en `EnemyService` o en reglas puras de `Shared/Rules` (preferible si se pueden probar).
- Cómo se empuja al personaje en la embestida (`LinearVelocity`, `AssemblyLinearVelocity` o `Humanoid:Move`), mientras recorra `dashDistance` en `dashSeconds`.
- El byte de estado en el paquete de la horda (sección 6.5).
- El dado del aturdimiento: `Random.new()` por servidor; no hace falta que sea determinista.
- Repartir un kit en varios archivos si pasa de ~400 líneas.
- Margen de la cadencia y del alcance de los puntos apuntados (por defecto, los de Alucard: 0,05 s y 4 studs).

## 9. Decisiones de esta conversación

- **Enfoque 1 (kit por personaje):** elegido por el usuario el 2026-12-01.
- **De D68 (usuario, 2026-11-30):** personaje desde el perfil + tecla C; el campo de flores cura a todos los de dentro; almas solo para Guts (aparecen si hay al menos uno); se permite repetir personaje.
- **Propuestas de Claude que el usuario no objetó** (D68 y esta conversación): kit base sin árboles; áreas calculadas en el servidor desde el apunte validado; levitación fuera (solo visual); el cliente mueve la embestida y el servidor controla la invulnerabilidad; `EnemyService` aprende aturdir, ralentizar y quemar.
- **Decisiones de Claude en este documento:**
  - la carga del Zoltraak la mide el servidor;
  - los gestos de Frieren los programa el servidor con la dirección de la petición;
  - la armadura empieza el enfriamiento al caer;
  - un alma que alcanzan dos Guts se la lleva el más cercano;
  - los efectos instantáneos los ve solo quien los lanza;
  - la invulnerabilidad pasa a contar fuentes.
