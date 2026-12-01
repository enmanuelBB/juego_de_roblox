# Fase 5: Guts y Frieren (plan de implementación)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** jugar una partida entera con Guts o con Frieren (kit base con rangos y sin árboles), con el personaje del perfil, y la tecla C para cambiarlo.

**Architecture:** `PlayerCombat` queda con lo común (remotes, topes, validación, elegir el kit) y cada personaje es un módulo `Server/Combat/Kits/<Nombre>` con la misma interfaz. El cliente tiene la misma forma (`Client/Kits/<Nombre>`). `EnemyService` aprende a aturdir, ralentizar y quemar.

**Tech Stack:** Luau (`--!strict` en `Shared/`), Rojo 7.7.1, Jest-Lua, MCP de Roblox Studio para verificar en Play.

**Spec:** `docs/superpowers/specs/2026-12-01-fase5-guts-frieren-design.md`

## Global Constraints

- El código va solo por archivos (`src/`, `tests/`). Nunca con `multi_edit` del MCP.
- `Shared/` no requiere nada de `Server/` ni de `Client/` y lleva `--!strict`.
- Los números salen de `GameData`: `Character("guts")`, `Character("maga")`, `Weapon("Espada")`, `Weapon("Baston")` y `Ability(id)`. Las armas van en nivel 0.
- Los datos están en metros y el mundo en studs (`Units.ToStuds`, 1 m = 3,5 studs). Se redondea con `Mathf.RoundToInt` y se normaliza con `Mathf.Normalize`.
- Primero el test (verlo fallar en Studio) y después el módulo. Los nombres de los tests van en español.
- **Antes de cerrar cada tarea:**
  - `bash scripts/verificar.sh`;
  - en modo Edit, `return require(game.ServerStorage.Tests.RunTests:Clone())()`, que devuelve `success`;
  - mirar también que `failedSuites` esté vacío.
- Los atributos de prueba siguen funcionando solo en Studio: `RangosDePrueba`, `NivelSangradoDePrueba` y `MultiplicadorDanoDePrueba`.
- **Commits:** los hace el usuario. Al final de cada tarea se anotan los archivos tocados para el mensaje de commit.

## Review Focus

1. **Cambiar de personaje a mitad de algo** (cargando el Zoltraak, con la armadura puesta, en plena embestida, con el campo puesto): no debe quedar ni invulnerabilidad, ni un multiplicador de daño recibido, ni velocidad cambiada, ni un campo huérfano. Lo prueba `kit:Stop("switch")` en la tarea 4 y en las de cada kit.
2. **Caer con la armadura o durante la embestida:** el jugador no puede quedar invulnerable ni con daño reducido estando caído o después de revivir. Las fuentes de invulnerabilidad se limpian en `Stop("downed")` (tareas 3, 6 y 8).
3. **Enemigo que muere a mitad de un área** (quemadura que mata dentro del cono, la salva que mata al primer objetivo): se usan listas propias y se mira `EnemyService.Get(id)` antes de cada daño (tareas 2, 6 y 8).
4. **Peticiones basura o repetidas:**
   - `Charge("release")` sin `begin`, o dos `begin` seguidos;
   - un punto del campo a 500 studs;
   - `CastAbility` del campo sin punto;
   - `SelectCharacter("noexiste")` o en plena ronda.
   
   Ninguna debe romper ni dar ventaja. Se cubren con las validaciones de las tareas 4, 6 y 8 y con la prueba en Play.
5. **Reiniciar la partida** tras un Game Over con almas en el suelo, un campo puesto o enemigos quemándose: todo se limpia (tareas 2, 6 y 8).

---

### Task 1: Reglas puras de Guts y Frieren

**Files:**
- Create: `src/Shared/Rules/GutsKit.luau`, `src/Shared/Rules/FrierenKit.luau`, `src/Shared/Rules/BeamHits.luau`
- Test: `tests/Rules/GutsKit.spec.luau`, `tests/Rules/FrierenKit.spec.luau`, `tests/Rules/BeamHits.spec.luau`

**Interfaces:**
- **Produce `GutsKit`** (cabecera: de `Shooting.cs` `SwingSword`, `WeaponState.Damage`, `FlameBurst.cs`, `GutsDash.cs` y `BerserkArmor.cs`, sin el árbol):
  - `GutsKit.SwordDamage(sword, level: number, berserkMultiplier: number): number`: `max(base, RoundToInt(base * berserkMultiplier))`, con base = `WeaponDefinition.DamageAt`.
  - `GutsKit.Empower(damage: number, sword): number`: `RoundToInt(damage * sword.furyDamageMultiplier)`.
  - `GutsKit.SwingInterval(sword, level: number, cadenceMultiplier: number): number`: `FireRateAt(sword, level) * cadenceMultiplier`.
  - `GutsKit.SwingArc(sword, armorArc: number?): number`: `max(sword.arcDegrees, armorArc)` si hay armadura, y si no `sword.arcDegrees`.
  - `GutsKit.FuryGain(sword, enemiesHit: number, furyGainMultiplier: number): number`: `FuryMeter.GainForHits(...) * mult`.
  - `GutsKit.Flame(ability, rank: number, swordDamage: number, empowered: boolean, sword): { Damage: number, Tick: number, Seconds: number, TickSeconds: number }`.
  - `GutsKit.DashShotDamage(ability, rank: number, swordDamage: number, empowered: boolean, sword): number`: `RoundToInt(SwordScaledDamageFor(...))`.
  - `GutsKit.InvulnerableSeconds(ability, shots: number): number`: `dashSeconds + riseSeconds + (shots - 1) * 0.12`.
- **Produce `FrierenKit`** (de `ZoltraakCaster.cs`, `ManaBeam.cs`, `FlowerField.cs` y `ManaPulseEffect.cs`):
  - `FrierenKit.ChargeFraction(chargeSeconds: number, heldSeconds: number): number`: usa `ZoltraakCharge` (`Begin`, `Tick(held)`, `Release`).
  - `FrierenKit.Zoltraak(staff, fraction: number): { Damage: number, Radius: number }`: el radio en metros.
  - `FrierenKit.PulseSpeedUp(dt: number, boost: number): number`: `dt * (boost - 1)`.
  - `FrierenKit.PulseTickSeconds = 0.25`.
- **Produce `BeamHits`** (de `PiercingBeam.cs`):
  - `BeamHits.Along(origin: Vector3, direction: Vector3, length: number, radius: number, points: { Vector3 }, radii: { number }): { number }`.
  - Devuelve los índices de los puntos cuyo cuerpo toca el cilindro, ordenados del más cercano al más lejano por la proyección sobre el rayo. Incluye los que ya tocan el origen.

- [ ] **Step 1: tests que fallan.** Con los valores de los datos:
  - `GutsKit.SwordDamage(espada, 0, 1) == 30`;
  - con `BerserkDamageAt(Armadura, 1)` es `RoundToInt(30 * ese)`;
  - `Empower(30, espada) == RoundToInt(30 * espada.furyDamageMultiplier)`;
  - `SwingArc(espada, nil) == espada.arcDegrees` y `SwingArc(espada, 360) == 360`;
  - `FuryGain(espada, 0, 1) == 0`;
  - `Flame` cuadra con `AbilityDefinition.FlameDamageFor` y `BurnTickDamageFor` (×2 potenciado);
  - `ChargeFraction(1.2, 0.6) ≈ 0.5`, `ChargeFraction(1.2, 5) == 1` y `ChargeFraction(1.2, 0) == 0`;
  - `Zoltraak(baston, 1).Damage == ZoltraakDamageAt(baston, 0, 1)`;
  - `BeamHits`: tres puntos en línea (a 2, 5 y 9) dan `{1,2,3}` en ese orden; uno fuera del radio queda fuera; uno detrás del origen queda fuera salvo que toque el origen; uno más allá del largo queda fuera.
- [ ] **Step 2:** correr la suite en Studio y ver que fallan (`failedSuites` lista los 3 `.spec`).
- [ ] **Step 3:** implementar los tres módulos.
- [ ] **Step 4:** `verificar.sh` + suite, todo en verde.

### Task 2: Efectos de estado y áreas en `EnemyService`

**Files:**
- Modify: `src/Server/Enemies/EnemyService.luau`

**Interfaces:**
- Consume: `StunRules.StunTimer`, `SlowRules`, `BurnState`, `MeleeCone`, `BeamHits.Along`.
- **Produce** (todo en studs y en la hora del servidor):
  ```luau
  EnemyService.Stun(id: number, seconds: number)          -- nada si es jefe o está muerto
  EnemyService.IsStunned(id: number): boolean
  EnemyService.Slow(id: number, fraction: number, seconds: number)
  EnemyService.Burn(id: number, seconds: number, damagePerTick: number, tickSeconds: number)
  EnemyService.IsBoss(id: number): boolean                -- def.tier ~= "Normal", como EnemyDefinition.IsBoss
  EnemyService.InCone(origin: Vector3, forward: Vector3, range: number, arcDegrees: number): { number }
  EnemyService.AlongBeam(origin: Vector3, direction: Vector3, length: number, radius: number): { number }
  EnemyService.Died -- ahora (id, def, position: Vector3)
  ```
- Campos nuevos en `Enemy`: `_stun: StunTimer`, `_slowMultiplier: number`, `_slowUntil: number` y `_burn: BurnState`. Se reinician al aparecer.

- [ ] **Step 1:** buscar en `EnemyDefinition.luau` cómo se sabe si un enemigo es jefe (como `IsBoss`) y usar eso.
- [ ] **Step 2:** en el paso de cada enemigo:
  - si está aturdido, se salta el movimiento y todos los ataques (portón, jugador y disparo), pero no el apilado;
  - la velocidad efectiva es `_speed * _speedMultiplier * _slowMultiplier`, sin ralentización mientras está `_controlled`;
  - al vencer `_slowUntil`, el multiplicador vuelve a 1;
  - la quemadura avanza con `_burn:Advance(dt)` y cada tick hace `Damage(id, tick)` mientras siga vivo.
- [ ] **Step 3:** `InCone` y `AlongBeam` recorren `list` una vez (vivos), con `BodyRadius` y `HitRadius`, y devuelven una lista nueva.
- [ ] **Step 4:** al disparar `Died`, se pasa también `enemy.Position`. Revisar con grep a quienes la escuchan (`RoundService` y `BossBrain`): no deben romperse.
- [ ] **Step 5:** comprobar con `execute_luau` en modo Edit que el módulo carga sin errores. La prueba de comportamiento va en la tarea 10.

### Task 3: `PlayerLife` por personaje

**Files:**
- Modify: `src/Server/Combat/PlayerLife.luau`

**Interfaces:**
- **Produce:**
  ```luau
  PlayerLife.SetCharacter(player: Player, characterId: string)   -- vida llena con su maxHealth y su velocidad
  PlayerLife.SetInvulnerable(player: Player, source: string, on: boolean)   -- antes (player, on); fuentes: "niebla", "embestida"
  PlayerLife.SetDamageTakenMultiplier(player: Player, m: number)
  PlayerLife.Drain(player: Player, amount: number)                -- no baja de 1, ignora la invulnerabilidad
  PlayerLife.Downed -- Signal(player) al caer
  ```
- Se quita `PlayerLife.CharacterId`. `character()` pasa a ser por jugador, y por defecto es `"alucard"` hasta que llegue `SetCharacter`.

- [ ] **Step 1:**
  - `Damage` multiplica por el multiplicador de daño recibido (`RoundToInt`, mínimo 1 si `amount > 0`);
  - con cualquier fuente de invulnerabilidad activa no hay daño;
  - al caer se limpian las fuentes y el multiplicador, y se dispara `Downed`.
- [ ] **Step 2:** actualizar la única llamada actual a `SetInvulnerable`, la de la niebla de Alucard (tarea 4).

### Task 4: Kits en el servidor, con Alucard primero, y cambio de personaje

**Files:**
- Create: `src/Server/Combat/Aim.luau`, `src/Server/Combat/Kits/Alucard.luau`
- Modify: `src/Server/Combat/PlayerCombat.luau`, `src/Shared/Net/Remotes.luau`

**Interfaces:**
- **Produce `Aim`:**
  - `Aim.Head(player): BasePart?`
  - `Aim.Root(player): BasePart?`
  - `Aim.ValidTarget(player, origin, direction, enemyId, rangeMeters): Enemy?` (la `validTarget` de hoy, con `reject`)
  - `Aim.ValidPoint(player, point: Vector3, rangeMeters: number): Vector3?`: nil si está a más de `ToStuds(range) + 4` de la cabeza; si hay pared de `Blockout` en medio, devuelve el punto de la pared.
  - `Aim.FirstWall(from: Vector3, to: Vector3): Vector3?`
- **Produce la interfaz de kit** (todas las funciones existen en cada kit; las que no aplican no hacen nada):
  ```luau
  Kit.new(player: Player, ranks: { number }, bleedLevel: number) -> kit
  kit:Fire(t, origin, direction, enemyId?)
  kit:Charge(t, phase: string, origin?, direction?, point?)
  kit:Cast(t, slot: number, origin?, direction?, target?)
  kit:Reload(t)
  kit:Step(t, dt)
  kit:Publish(t, set: (name: string, value: any) -> ())
  kit:Stop(reason: "reset" | "switch" | "downed")
  kit:CanAct(t): boolean
  ```
- **`Remotes`** agrega `"Charge"` y `"SelectCharacter"` al tipo `Name`.
- **`PlayerCombat`:**
  - Publica `Personaje`.
  - Atiende `SelectCharacter(id)`:
    - `GameData.Character(id)` tiene que existir;
    - `data.characters[id]` tiene que existir;
    - la partida no puede haber empezado (`not RoundService.IsStarted()`) o tiene que estar en Game Over;
    - entonces: `kit:Stop("switch")`, guarda `data.selectedCharacter = id`, crea el kit nuevo y llama a `PlayerLife.SetCharacter`.
  - Tope de peticiones: `RateLimiter.new(2, 2)` para `SelectCharacter` y `RateLimiter.new(10, 4)` para `Charge`.

- [ ] **Step 1:** mover a `Kits/Alucard.luau` todo lo de Alucard sin cambiar ninguna regla. La niebla usa `SetInvulnerable(player, "niebla", ...)`. `CanAct` es falso con la niebla activa.
- [ ] **Step 2:** `PlayerCombat` queda solo con lo común: tabla `KITS = { alucard = Alucard, guts = Guts, maga = Frieren }` (Guts y Frieren entran en las tareas 6 y 8; hasta entonces, sin entrada) y `PlayerLife.Downed` conectado a `kit:Stop("downed")`.
- [ ] **Step 3:** `verificar.sh` + suite + Play corto con Alucard (disparar, Q/E/F y reiniciar), con permiso del usuario. Todo debe seguir igual que antes.

### Task 5: Cliente con kits, entrada nueva y HUD

**Files:**
- Create: `src/Client/Aim.luau`, `src/Client/Kits/Alucard.luau`
- Modify: `src/Client/Combat.luau`, `src/Client/Input.luau`, `src/Client/UI/DebugHud.luau`

**Interfaces:**
- **Produce `Client/Aim`:**
  - `Aim.Head(): BasePart?`
  - `Aim.Target(rangeStuds): (Vector3, number?)` (la `aim` de hoy)
  - `Aim.GroundPoint(rangeStuds): Vector3`: el punto apuntado, bajado al suelo con un raycast vertical; si no hay suelo, a la altura de los pies.
- **Produce `Input`:**
  - acciones nuevas `"Aim"` (MouseButton2, ButtonL2 y botón táctil "Básico") y `"SwitchCharacter"` (C, sin botón táctil);
  - la señal `Input.Released(action)`;
  - `Input.IsHeld(action): boolean`.
- **Produce el kit del cliente:**
  - `ClientKit.Start(): ()`
  - `ClientKit.Stop(): ()`
  - `ClientKit.OnPressed(action)`
  - `ClientKit.OnReleased(action)`
  - `ClientKit.Step(dt)` (para repetir mientras se mantiene).
- **`Combat`** elige el kit por `player:GetAttribute("Personaje")` y lo cambia con `GetAttributeChangedSignal`. `SwitchCharacter` manda `SelectCharacter` con el siguiente de la lista `{ "alucard", "guts", "maga" }`.

- [ ] **Step 1:** mover lo de Alucard a `Client/Kits/Alucard.luau` sin cambios de comportamiento.
- [ ] **Step 2:** el HUD muestra:
  - siempre: Personaje;
  - Guts: `Furia/FuriaMax`, Armadura y Embistiendo;
  - Frieren: `Mana/ManaMax`, la carga (desde `CargandoDesde`), Pulso y Campo.
- [ ] **Step 3:** `verificar.sh` + suite + Play corto: C cambia el atributo `Personaje` antes de empezar y no cambia nada con la ronda en curso.

### Task 6: Guts en el servidor, con las almas

**Files:**
- Create: `src/Server/Combat/Kits/Guts.luau`, `src/Server/Combat/Souls.luau`
- Modify: `src/Server/Combat/PlayerCombat.luau` (entrada `guts`, `Souls.Start()`, `Souls.Clear()` al reiniciar)

**Interfaces:**
- Consume: `GutsKit`, `FuryMeter`, `BerserkDrain`, `TargetPicker.PlanShots`, `EnemyService.InCone/Stun/Burn/IsStunned`, `PlayerLife.SetInvulnerable/SetDamageTakenMultiplier/Drain/Heal`.
- **Produce:**
  - `Souls.Start()`
  - `Souls.Clear()`
  - `Souls.Step(t)` (lo llama el `Heartbeat` de `PlayerCombat`)
  - `Souls.SetGutsPlayers(fn: () -> { Player })` (los Guts de pie)
- **Atributos:** `Furia`, `FuriaMax`, `Armadura` y `Embistiendo`.

- [ ] **Step 1: espada.**
  - `Fire` comprueba la cadencia con `SwingInterval(..., armadura and ability.cadenceMultiplier or 1)` y `FireTolerance`, y programa el golpe en `t + sword.hitDelay` (cola en el kit, la procesa `Step`).
  - El golpe usa `InCone(raíz, Flat(direction), ToStuds(range), SwingArc)`.
  - Si el cono está vacío, no pasa nada. Si no:
    - `empowered = fury:TryConsume()`;
    - daño `SwordDamage` (o `Empower` si va potenciado) a cada uno;
    - aturdimiento si va potenciado o si `StunRules.Roll(StunChanceAt(sword, 0), rng:NextNumber())` (`stunSeconds`), y solo si sigue vivo;
    - si no va potenciado, suma `FuryGain(..., armadura and ability.furyGainMultiplier or 1)`.
- [ ] **Step 2: Q Llamarada.**
  - Cono `range`/`coneDegrees` desde la raíz.
  - La carga se gasta siempre.
  - Si hay objetivos: `empowered = fury:TryConsume()`, el daño de `Flame` y `EnemyService.Burn` a cada uno que siga vivo.
- [ ] **Step 3: E Embestida.**
  - Gasta la carga y llama a `SetInvulnerable(player, "embestida", true)`.
  - Atributo `Embistiendo` = true por `dashSeconds`.
  - En `t + dashSeconds + riseSeconds`:
    - `PlanShots(raíz, posiciones, ToStuds(shotRange), 1)`;
    - si hay plan: `fury:TryConsume()` y daño `DashShotDamage` al objetivo; si murió, al vivo más cercano dentro del alcance;
    - sin plan no gasta Furia.
  - Quita la invulnerabilidad en `t + InvulnerableSeconds(ability, 1)`.
- [ ] **Step 4: F Armadura.**
  - Con la armadura puesta, F la apaga siempre: `TurnOff` y después `charges:TryUse(t)`.
  - Al ponérsela:
    - no gasta la carga (el enfriamiento empieza al apagarla);
    - rugido `Stun` a los de `InRadius(raíz, ToStuds(roarRadius))`;
    - `SetDamageTakenMultiplier(max(0.1, damageTakenMultiplier))`;
    - `drain:Reset()`.
  - `Step`: `Drain(player, BerserkDrain.Allowed(vida, drain:Advance(dt, vidaMax, BerserkDrainAt(rank))))` y se apaga con `ShouldStop`.
  - Necesita que `PlayerLife` exponga la vida actual y la máxima (leer los atributos `Vida` y `VidaMax`).
- [ ] **Step 5: `Stop`.**
  - Común a todas las razones: vacía la cola de golpes, quita la invulnerabilidad "embestida" y apaga la armadura.
  - `"downed"`: además gasta la carga de la armadura si estaba puesta.
  - `"reset"` y `"switch"`: sin enfriamiento.
- [ ] **Step 6: `Souls`.**
  - Al morir un enemigo, si `#gutsPlayers() > 0`: una esfera de neón anclada, sin colisión ni consultas, en `workspace.Almas`, a 0,6 m sobre el muerto; de 0,35 m (0,7 si es jefe) × `StudsPerMeter`.
  - `Step`:
    - caduca a `soulLifetime`;
    - cada alma va al Guts de pie más cercano dentro de `ToStuds(soulPickupRadius)` (`SoulRules.IsWithinReach`, en studs);
    - cura `SoulRules.HealAmount(VidaMax, soulHealFraction, esJefe, soulBossMultiplier)`.
  - `Clear` borra todas.
- [ ] **Step 7:** `verificar.sh` + suite.

### Task 7: Guts en el cliente

**Files:**
- Create: `src/Client/Kits/Guts.luau`

- [ ] **Step 1:**
  - **`Fire`:** mantener repite, con la cadencia leída del arma (`FireRateAt(espada, 0)`, ×`cadenceMultiplier` si el atributo `Armadura` está activo). Manda `Fire(cabeza, dirección de la mira)` y dibuja una cuña provisional (`Debris`, 0,15 s) del alcance y el arco.
  - **Q:** manda `CastAbility(1, cabeza, dirección)` y dibuja una cuña naranja.
  - **E:** `DashRules.Direction(MoveDirection del Humanoid, mira plana)` y manda `CastAbility(2, cabeza, dirección)`.
    - Si `ListoEn2` permite lanzarla, empuja la raíz `ToStuds(dashDistance)` en `dashSeconds`, con un `LinearVelocity` temporal o `AssemblyLinearVelocity` sostenida.
    - La salva se dibuja como una línea roja cuando cambia `Embistiendo` a false. El objetivo exacto no se conoce: basta con un destello en la raíz.
  - **F:** `CastAbility(3)`.
- [ ] **Step 2:** `verificar.sh` + suite.

### Task 8: Frieren en el servidor

**Files:**
- Create: `src/Server/Combat/Kits/Frieren.luau` (si pasa de ~400 líneas, separar `Kits/FlowerField.luau`)
- Modify: `src/Server/Combat/PlayerCombat.luau` (entrada `maga`)

**Interfaces:**
- Consume: `FrierenKit`, `ManaPool`, `FlowerFieldRules` (`ClampPoint`, `Contains`, `HealOverTime`), `BeamAim.Direction`, `EnemyService.AlongBeam/InRadius/Stun/Slow`, `Aim.ValidTarget/ValidPoint/FirstWall`.
- **Atributos:** `Mana` (entero, solo cuando cambia), `ManaMax`, `CargandoDesde`, `Pulso` y `Campo`.

- [ ] **Step 1: maná.** `ManaPool.new(staff.manaMax, ManaRegenAt(staff, 0))`, con `Tick(dt)` en `Step`.
- [ ] **Step 2: disparo básico.** `Fire` con cadencia `FireRateAt(baston, 0)` y `FireTolerance`, `Aim.ValidTarget(..., baston.range)` y `Damage(id, DamageAt(baston, 0) * test multiplier)`.
- [ ] **Step 3: Zoltraak.**
  - **`Charge("begin")`:**
    - con el pulso activo, no hace nada (el disparo instantáneo va por `release` sin `begin`);
    - si no, exige `t >= nextAllowed` y `mana >= zoltraakManaCost`, y anota `chargeStart = t` (y el atributo).
  - **`Charge("release", origen, dirección, punto)`:**
    - el punto pasa por `ValidPoint(..., zoltraakRange)`; si no es válido, se pierde;
    - con el pulso activo: fracción 1, sin maná y con pausa `zoltraakInstantPause`;
    - si no: exige `chargeStart` y calcula la fracción con `ChargeFraction(zoltraakChargeSeconds, t - chargeStart)`; si no alcanza `TrySpend(zoltraakManaCost)`, no sale; pausa `zoltraakPause`.
    - Explosión: `InRadius(punto, ToStuds(Radius))` y `Damage` con `FrierenKit.Zoltraak`.
  - **`Charge("cancel")`** y una carga de más de 10 s: se cancela sin gastar nada.
- [ ] **Step 4: gestos pendientes (Q y F con `castSeconds > 0`).**
  - Se guarda `{ slot, at = t + castSeconds, origin, direction }` solo si no hay otro pendiente y alcanza el maná.
  - En `Step`, al llegar `at`: si sigue de pie y la partida sigue, se ejecuta.
- [ ] **Step 5: Q Rayo.**
  - Al ejecutarse: `TrySpend(abilityManaCost)` (si falla, no gasta la carga) y `charges:TryUse`.
  - Dirección `BeamAim.Direction(cabeza, punto, dirección)`, donde punto = `origen + dirección`. Largo `ToStuds(abilityRange)`, cortado en `FirstWall`.
  - Daño `AbilityDamageAt(baston, 0)` con `AlongBeam(..., ToStuds(abilityBeamRadius))`.
  - El enfriamiento de la casilla del rayo se configura con `AbilityCooldownAt(baston, 0)`, no con el rango.
- [ ] **Step 6: E Campo.**
  - `CastAbility(2, origen, dirección, punto)` exige un `Vector3` finito.
  - Punto = `FlowerFieldRules.ClampPoint(raíz, punto, ToStuds(fieldPlaceRange))` y después `ValidPoint` con alcance `fieldPlaceRange`.
  - `TrySpend(manaCost)` y `charges:TryUse`.
  - Crea un disco en `workspace.Efectos` (cilindro anclado, rosado, 0,5 de transparencia y sin colisión) que dura `DurationAt(rank)`; un campo nuevo reemplaza al anterior.
  - Cada `fieldTickSeconds`:
    - a cada jugador de pie dentro (`Contains`), `HealOverTime` propio de ese jugador → `PlayerLife.Heal`;
    - a cada enemigo dentro (`Contains` con `BodyRadius`), `Slow(fieldSlowFraction, 2 * tick)`.
- [ ] **Step 7: F Pulso.**
  - Al ejecutarse: `TrySpend(manaCost)` y `charges:TryUse`.
  - `Stun(pulseStunSeconds)` a `InRadius(raíz, ToStuds(radius))`.
  - Activo por `DurationAt(rank)`.
  - Cada 0,25 s, `Slow(pulseSlowFraction, 0.5)` en el radio alrededor de la raíz actual.
  - En cada `Step`, `charges[q/e]:SpeedUp(PulseSpeedUp(dt, pulseCooldownBoost))`.
- [ ] **Step 8: `Stop`.**
  - Común a todas las razones: corta la carga y los pendientes.
  - `"reset"` y `"switch"`: también borran el campo y apagan el pulso.
  - `"downed"`: el campo y el pulso siguen su curso.
- [ ] **Step 9:** `verificar.sh` + suite.

### Task 9: Frieren en el cliente

**Files:**
- Create: `src/Client/Kits/Frieren.luau`

- [ ] **Step 1:**
  - **`Aim` (clic derecho):** mantener repite el disparo básico a `FireRateAt(baston, 0)`. Usa `Aim.Target(ToStuds(range))`, manda `Fire` y dibuja una línea celeste.
    - Si el campo se está colocando, el clic derecho lo cancela y no dispara.
  - **`Fire` (clic izquierdo):**
    - al apretar, `Charge("begin")`; al soltar, `Charge("release", cabeza, dir, Aim.GroundPoint(ToStuds(zoltraakRange)))` y una esfera provisional del radio que corresponde a la carga local;
    - con `Pulso` activo, cada clic manda solo `release`;
    - si el campo se está colocando, el clic izquierdo lo confirma.
  - **Q:** `CastAbility(1, cabeza, dir)` y una línea gruesa tras `castSeconds`.
  - **E:**
    - primera pulsación: abre la colocación, con un anillo que sigue `GroundPoint`, clampado localmente a `fieldPlaceRange`;
    - segunda pulsación o clic izquierdo: `CastAbility(2, cabeza, dir, punto)`;
    - clic derecho: cancela sin mandar nada.
  - **F:** `CastAbility(3)`.
- [ ] **Step 2:** `verificar.sh` + suite.

### Task 10: Prueba en Play, rendimiento y documentación

**Files:**
- Modify: `../la primera nunca se olvida/docs/PLAN_MIGRACION_ROBLOX.md` (estado de la fase 5 y una línea en el registro)
- Modify: `../la primera nunca se olvida/notas/DECISIONES.md` (D68 pasa a "hecha", con las decisiones de Claude del diseño)

- [ ] **Step 1:** con permiso del usuario, una sesión de Play que responda:
  - **Cambio:** ¿C cambia entre los tres antes de empezar y no en plena ronda?
  - **Guts:**
    - la espada aturde y carga Furia, y con la barra llena el golpe sale potenciado y la gasta;
    - la llamarada quema;
    - en la embestida no recibe daño y la salva pega;
    - la armadura drena hasta 1, se apaga y su enfriamiento empieza al apagarla;
    - las almas curan.
  - **Frieren:**
    - el maná baja y se regenera;
    - el Zoltraak cargado hace más daño que el rápido;
    - el rayo atraviesa y se detiene en la pared;
    - el campo cura y frena;
    - el pulso aturde y vuelve instantáneo el Zoltraak.
  - **Alucard:** igual que antes.
  - **Servidor:** `HordaServidorMs` con 150 enemigos (`EnemigosExtraDePrueba`) y efectos de estado, que debe quedar en ≤ 5 ms de promedio.
  
  Las acciones se fuerzan con `execute_luau` del lado del servidor donde no se pueda pulsar (como en las fases 3 y 4), y se mira la consola.
- [ ] **Step 2:** actualizar el plan de migración y `DECISIONES.md`.
- [ ] **Step 3:** dar al usuario los comandos de commit con la lista de archivos.
