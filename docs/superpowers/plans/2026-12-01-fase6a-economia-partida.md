# Fase 6, proyecto 1: economía de la partida (plan de implementación)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** que matar dé oro a todos los de pie, que el oro se gaste en mejorar el arma en una estación junto al portón y que el Game Over muestre un resumen, con la primera UI de Fusion.

**Architecture:**
- **Servidor:** `Server/Economy/Gold` (oro por jugador, atributo `Oro`) y `Server/Economy/UpgradeStation` (remote `BuyUpgrade`). Los niveles de mejora viven en cada kit (`kit:Upgrade(kind)`). `RoundService` publica el atributo `Resumen` en el Game Over.
- **Cliente:** `Client/UI/` con Fusion 0.3: tema, componentes, raíz con pila de menús, HUD de oro, menú de mejoras y resumen.

**Tech Stack:** Luau, Rojo, Fusion 0.3.0 (`Fusion.scoped(Fusion)`, `scope:New`, `scope:Value`, `scope:Computed`, `peek`, `Children`, `OnEvent`), Jest-Lua, MCP de Studio.

**Spec:** `docs/superpowers/specs/2026-12-01-fase6a-economia-partida-design.md`

## Global Constraints

- El código va solo por archivos; el mapa, con `execute_luau` + `save_place`.
- `Shared/` es puro y `--!strict`.
- Primero el test.
- **Antes de cerrar cada tarea:** `bash scripts/verificar.sh` y `RunTests` (`success`, con `failedSuites` en 0).
- Los números vienen del asset (`moneyReward`, `*Upgrade.step/limit/basePrice/priceIncrease/priceGrowth/maxLevel`). Las mejoras disponibles son las de `WeaponDefinition.UpgradeLabel`, y Sangrado solo si `AppliesBleed`.
- Validación de `BuyUpgrade`:
  - `kind` en `UpgradeType.Order`;
  - el arma la tiene;
  - nivel menor que `maxLevel`;
  - oro suficiente;
  - de pie;
  - distancia de la raíz a la estación ≤ `MaxActivationDistance` + 4 studs;
  - tope `RateLimiter.new(5, 3)`.
- El oro es de la partida: atributo `Oro`, que vuelve a 0 con `RoundService.Restarted`.
- UI: botones ≥ 44 px de alto con el `UIScale`; navegación con mando (`Selectable`, `GuiService.SelectedObject`); B o Escape cierran el menú.
- Los commits los hace el usuario.

## Review Focus

1. **Comprar durante una recarga o con maná a medias:** no se pierden las balas ni el maná (`SetTimes` y `Configure` sin rellenar). Tarea 1 (tests de `PistolState.SetTimes`) y tarea 2.
2. **Peticiones repetidas o falsas** (`BuyUpgrade("Bleed")` con Guts, 50 compras por segundo, desde lejos, caído): se rechazan sin cobrar. Tarea 3.
3. **Reiniciar con un menú abierto o con el oro en mitad de una animación:** el oro vuelve a 0, el menú se cierra o se refresca, y el resumen desaparece. Tareas 3, 5 y 6.
4. **Pantalla chica de celular:** el menú no se corta y los botones se pueden tocar. Captura en la tarea 7.
5. **Cambiar de personaje (C) en el Game Over:** el menú muestra las mejoras del arma nueva y el oro sigue en 0. Tarea 6.

---

### Task 1: Reglas puras: vista previa de mejoras y reajustes sin perder estado

**Files:**
- Create: `src/Shared/Rules/UpgradePreview.luau`, `tests/Rules/UpgradePreview.spec.luau`
- Modify: `src/Shared/Rules/PistolState.luau` (+ `tests/Rules/PistolState.spec.luau`) y `src/Shared/Rules/AbilityCharges.luau` (+ `tests/Rules/AbilityCharges.spec.luau`)

**Interfaces (produce):**
- `UpgradePreview.Kinds(weapon): { UpgradeType }`: las que tiene el arma, en el orden de `UpgradeType.Order`; Bleed solo si `AppliesBleed`.
- `UpgradePreview.Of(weapon, kind, level): { Label: string, Level: number, Max: number, Price: number?, Now: string, Next: string? }`:
  - `Price` y `Next` son nil en el tope;
  - `Now`/`Next` son el valor del stat en texto: segundos con 2 decimales para la cadencia y la recarga, entero para el daño y el poder del bastón, porcentaje para Aturdir, "X/s" para el maná y "N pilas" para el sangrado.
- `PistolState.SetTimes(self, fireInterval: number, reloadTime: number)`: cambia los tiempos sin tocar los cargadores ni una recarga en curso.
- `AbilityCharges.SetRecharge(self, seconds: number)`: cambia el tiempo de recarga sin llenar las cargas; la recarga en curso termina igual.

- [ ] **Step 1: tests que fallan.**
  - **`UpgradePreview`:**
    - `Kinds(pistola) == {FireRate, Reload, Damage, Bleed}` y `Kinds(espada) == {FireRate, Reload, Damage}`;
    - `Of(pistola, "Damage", 0).Price == UpgradeStat.PriceAt(pistola.damageUpgrade, 0)`;
    - con `level = maxLevel`, `Price == nil` y `Next == nil`;
    - `Of(espada, "Reload", 0).Label == "Aturdir"` y `Now == "0%"`;
    - `Of(baston, "Reload", 0).Now == "4/s"`.
  - **`PistolState.SetTimes`:** tras disparar 3 balas, `SetTimes` conserva `Magazines():Total()`; el siguiente disparo respeta el intervalo nuevo.
  - **`AbilityCharges.SetRecharge`:** con una carga gastada en `t = 0` y recarga 10, `SetRecharge(5)` no llena la carga, y `Available(10) == 1`.
- [ ] **Step 2:** `RunTests` en Studio y ver que fallan.
- [ ] **Step 3:** implementar.
- [ ] **Step 4:** `verificar.sh` + `RunTests` en verde.

### Task 2: Oro y niveles de mejora en los kits

**Files:**
- Create: `src/Server/Economy/Gold.luau`
- Modify: `src/Server/Combat/Kits/{Common,Alucard,Guts,Frieren}.luau`, `src/Server/Combat/PlayerCombat.luau`, `src/Server/Main.server.luau`

**Interfaces:**
- **`Gold`:**
  - `Gold.Start()`: escucha `EnemyService.Died` y `RoundService.Restarted`;
  - `Gold.Of(player): number`
  - `Gold.TrySpend(player, amount): boolean`
  - `Gold.Earned(player): number`
  - `Gold.ResetAll()`
  - Usa `PlayerCombat`? No: los de pie se piden con una función que se inyecta (`Gold.SetStanding(fn)`), para no crear un ciclo de `require`.
- **Kits:**
  - `kit:Weapon(): any`
  - `kit:UpgradeLevel(kind): number`
  - `kit:Upgrade(kind): boolean` (false si el arma no la tiene o está al tope; no cobra).
  - `Common.WeaponLevel` se borra: cada kit usa `self._levels[kind]`.
- **`PlayerCombat.UpgradeKit(player, kind): boolean`** y **`PlayerCombat.KitOf(player): any?`** para la estación.

- [ ] **Step 1: `Gold`.** Al morir un enemigo, `+def.moneyReward` a cada jugador de pie: los que devuelve `PlayerCombat.Standing()`, con cualquier personaje y no caídos. Al reiniciar, 0.
- [ ] **Step 2: Alucard.**
  - `FireRateAt` y `ReloadTimeAt` con `_levels` van a `PistolState.SetTimes`;
  - el daño es `Common.TestDamage(DamageAt(w, Damage))` y rehace `_perStack`;
  - `BulletHit(weapon, level)` usa `_levels.Bleed`.
- [ ] **Step 3: Guts.** `SwordDamage(sword, _levels.Damage, ...)`, `SwingInterval(sword, _levels.FireRate, ...)` y `StunChanceAt(sword, _levels.Reload)`.
- [ ] **Step 4: Frieren.**
  - `FireRateAt` / `DamageAt` / `ZoltraakDamageAt` / `AbilityDamageAt` usan su nivel;
  - `_mana:Configure(manaMax, ManaRegenAt(staff, Reload))`;
  - `charges[beam]:SetRecharge(AbilityCooldownAt(staff, Reload))`.
  - `FrierenKit.Zoltraak` recibe el nivel de Poder: agregar el parámetro `powerLevel` y actualizar su test.
- [ ] **Step 5:** `verificar.sh` + `RunTests`.

### Task 3: Estación de mejoras (servidor y mapa)

**Files:**
- Create: `src/Server/Economy/UpgradeStation.luau`
- Modify: `src/Shared/Net/Remotes.luau` (`"BuyUpgrade"`), `src/Server/Main.server.luau`
- Mapa: `workspace.Blockout.BLOCKOUT_EstacionMejoras` (Part 4×3×4, anclada, gris oscuro) con `ProximityPrompt` (`ActionText` "Mejorar arma", `ObjectText` "Estación", `MaxActivationDistance` 10, `RequiresLineOfSight` false, `HoldDuration` 0, `KeyboardKeyCode` G, `GamepadKeyCode` ButtonY). Va a un costado del camino, ~15 studs delante del portón (`BLOCKOUT_Porton` en (0, 13, -100)). Se guarda con `save_place`.

**Interfaces:**
- Consume: `Gold.TrySpend`, `PlayerCombat.KitOf`, `PlayerCombat.UpgradeKit`, `PlayerLife.IsDown` y `UpgradePreview.Kinds`.
- Produce: el atributo `MejorasCompradas` (número) en el jugador, y `UpgradeStation.Purchases(player): number`.

- [ ] **Step 1:** construir la pieza en Studio, comprobar con una captura y guardar la place.
- [ ] **Step 2:** `UpgradeStation.Start()`: valida en este orden (rate limit, tipo, kit, de pie, distancia, `Kinds` contiene `kind`, no tope, `TrySpend(precio)`) y después llama a `UpgradeKit`. Si `UpgradeKit` devuelve false tras cobrar, devuelve el oro (no debería pasar). Reinicio: `MejorasCompradas` vuelve a 0.
- [ ] **Step 3:** `verificar.sh` + `RunTests`.

### Task 4: Resumen de la partida

**Files:**
- Modify: `src/Server/Round/RoundService.luau`; `src/Server/Economy/Gold.luau` si hace falta

**Interfaces (produce):** en el Game Over, cada jugador recibe el atributo `Resumen` (JSON):

```
{ mode, zone, round, overtime, seconds, kills, gold, upgrades, cause }
```

- `kills` son las muertes del equipo en la partida;
- `seconds` cuenta desde que empieza la ronda 1;
- `cause` es `"gate"`.

Al reiniciar, `Resumen` vuelve a nil.

- [ ] **Step 1:** `RoundService` cuenta las muertes (`EnemyService.Died`) y el inicio de la partida. En `finish()`, por cada jugador: `HttpService:JSONEncode(...)` con `Gold.Earned` y `UpgradeStation.Purchases`. Para no crear un ciclo de `require`, `RoundService` recibe un proveedor: `RoundService.SetSummaryExtras(fn(player) -> {gold, upgrades})`.
- [ ] **Step 2:** `verificar.sh` + `RunTests`.

### Task 5: Base de la UI con Fusion y HUD de oro

**Files:**
- Create: `src/Client/UI/Theme.luau`, `src/Client/UI/Components.luau`, `src/Client/UI/Root.luau`, `src/Client/UI/GoldHud.luau`
- Modify: `src/Client/Main.client.luau`, `src/Client/CameraController.luau`, `src/Client/Combat.luau`, `src/Client/UI/DebugHud.luau`

**Interfaces (produce):**
- `Theme`: `Background`, `Panel`, `Text`, `Muted`, `Gold`, `Disabled`, `Accent`, `Font`, `FontBold`, `Padding`, `Corner`.
- `Components.Panel(scope, props)`, `Components.Label(scope, props)`, `Components.Button(scope, { Text, Enabled: Value<boolean> | boolean, OnClick, Size?, LayoutOrder? })`: devuelve el `TextButton` con `Selectable = true`.
- **`Root`:**
  - `Root.Gui(): ScreenGui` (`ResetOnSpawn` false, `IgnoreGuiInset` false, `ScreenInsets.CoreUISafeInsets`, `UIScale` = clamp(alto / 1080, 0,6, 1,2) que se rehace al cambiar el tamaño);
  - `Root.OpenMenu(name, frame, firstSelectable?)`, `Root.CloseMenu(name)`, `Root.AnyMenuOpen(): boolean`;
  - la señal `Root.MenuChanged`.
  - B (`ButtonB`) y Escape cierran el de arriba.
- `CameraController`: si `Root.AnyMenuOpen()`, no fuerza `LockCenter` (`MouseBehavior.Default`) y deja `MouseIconEnabled` en true.
- `Combat`: con un menú abierto no pasa `Pressed`/`Released` a los kits; solo `Restart` y `SwitchCharacter` siguen.
- **`GoldHud`:** el oro arriba a la derecha (`Oro`) y un "+N" que sube 20 px y se desvanece en 0,6 s; suma lo que entra en 0,2 s.

- [ ] **Step 1:** implementar y probar en Play: el HUD de oro aparece y sube al matar (`Oro`). `DebugHud` ya no muestra el oro.
- [ ] **Step 2:** `verificar.sh` + `RunTests`.

### Task 6: Menú de mejoras y resumen

**Files:**
- Create: `src/Client/UI/UpgradeMenu.luau`, `src/Client/UI/RunSummary.luau`
- Modify: `src/Client/Main.client.luau`, `src/Client/UI/DebugHud.luau` (se quita la línea de Game Over)

**Interfaces:**
- Consume: `UpgradePreview.Kinds/Of`, `GameData.Character(Personaje).startingWeapons[1]`, los atributos `Oro`, `Mejora<Kind>` (niveles que publica el kit: agregar en la tarea 2 `set("Mejora"..kind, nivel)`) y `Resumen`, `Root.OpenMenu` y `Remotes.Get("BuyUpgrade")`.
- **`UpgradeMenu`:**
  - se abre con `ProximityPromptService.PromptTriggered`, si el prompt es el de `BLOCKOUT_EstacionMejoras`;
  - se cierra si la raíz se aleja más de 14 studs, al caer, al cerrarlo, o al cambiar `Personaje` (se rehace con el arma nueva);
  - una columna por `Kinds(weapon)`: nombre, "Nivel a/b", "now → next" y botón con el precio, o "MÁX";
  - el botón queda deshabilitado si `Oro < Price` o si está al tope.
- **`RunSummary`:**
  - visible mientras exista `Resumen`;
  - título "LA BASE HA CAÍDO", "modo · zona · ronda N (+X s de tiempo extra)" y las filas de duración (`Format`), enemigos, oro y mejoras;
  - botón "Reiniciar (Enter)" que manda `Restart`.

- [ ] **Step 1:** implementar.
- [ ] **Step 2:** `verificar.sh` + `RunTests`.

### Task 7: Prueba en Play y documentación

- [ ] **Step 1: Play.**
  - matar sube el `Oro` de todos los de pie;
  - el prompt abre el menú;
  - comprar Daño, Cadencia y Recarga con Alucard cambia `Mejora*`, descuenta el oro y acorta el intervalo;
  - peticiones forzadas por código sin oro, lejos y con un tipo inválido (Bleed con Guts) se rechazan;
  - Game Over muestra el resumen; al reiniciar, el oro está en 0 y los niveles en 0.
- [ ] **Step 2:** capturas del menú y del resumen a 1920×1080 y a un tamaño de celular.
- [ ] **Step 3:** quitar los atributos de prueba que se hayan puesto y guardar la place si cambió el mapa.
- [ ] **Step 4:** actualizar el plan de migración (fase 6, proyecto 1) y `notas/DECISIONES.md` (D69), y dar los comandos de commit.
