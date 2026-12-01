# Fase 6, proyecto 2: progresión y ritmo de rondas (plan de implementación)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:**
- la partida empieza por votación y tiene pausas de 20 s que se saltan si todos están listos;
- las habilidades se desbloquean y suben dentro de la partida (nivel de partida estilo LoL, también en plena ronda con Ctrl+Q/E/F o con el "+" táctil);
- las mejoras de arma están en un panel solo en la pausa;
- el nivel permanente da puntos de árbol.

**Architecture:**
- `RoundService` lleva las fases y los votos.
- `Server/Run/RunProgress` lleva el nivel, la XP, los puntos y los rangos de la partida por jugador (con las reglas de `Progression`) y avisa a `PlayerCombat`, que llama a `kit:SetRanks`.
- `Server/Progress/CharacterXp` suma la XP al perfil y da los puntos de árbol.
- `Server/Economy/WeaponUpgrades` reemplaza a `UpgradeStation`.
- **Cliente:** `TopBar`, `UpgradePanel`, `LevelHud` y `Toasts` con Fusion.

**Tech Stack:** Luau, Rojo, Fusion 0.3, Jest-Lua, MCP de Studio.

**Spec:** `docs/superpowers/specs/2026-12-01-fase6b-progresion-design.md`

## Global Constraints

- Lo de siempre: el código va por archivos; `Shared` es puro y estricto; primero el test; `verificar.sh` + `RunTests` (con `failedSuites` en 0) al cerrar cada tarea; los commits los hace el usuario.
- **Números:**
  - curva de partida: `100 + 50 × (nivel − 1)`, con tope en 18;
  - 8 puntos de árbol por nivel permanente (`AddPointsCapped`);
  - pausa de 20 s;
  - cuenta atrás de 3 s;
  - XP por muerte: `def.xpReward`; por ronda: `Progression.WaveBonusXp(ronda)`, para todos los de pie.
- **Votos:**
  - para empezar, todos los jugadores del servidor;
  - para saltar la pausa, todos los de pie;
  - un voto por jugador, que se puede quitar;
  - se borran al cambiar de fase.
- **`SpendAbilityPoint(slot: 1..3 | "bleed")`:** en cualquier fase salvo `Over`, de pie, con tope de 5/s.
- **`BuyUpgrade`:** solo en la pausa.
- **Los rangos del perfil no se usan.** `RangosDePrueba` (Studio) fija los rangos de la partida al empezar.

## Review Focus

1. **Un jugador se va con un voto puesto o en plena votación:** la cuenta usa a los que están, y si con eso ya votaron todos, avanza. Tarea 1 (test de `VoteTally.Remove`) y tarea 2.
2. **Subir la definitiva en plena ronda mientras está activa, o subir una habilidad en recarga:** no se reinicia la carga ni se corta el efecto. Tarea 3 (`SetRanks`).
3. **Ctrl+Q sin puntos o con la habilidad en su tope:** no lanza ni gasta nada. Tareas 3 y 6.
4. **Reiniciar:** el nivel de partida vuelve a 1, los rangos a 0 y los puntos a 1, y la fase vuelve a la espera. El nivel permanente no se toca. Tareas 2 y 3.
5. **Cambiar de personaje (C) en la espera:** los rangos de partida vuelven a 0 con el personaje nuevo. Tarea 3.

---

### Task 1: Reglas puras

**Files:**
- Create: `src/Shared/Rules/RunLevel.luau`, `src/Shared/Rules/VoteTally.luau`
- Test: `tests/Rules/RunLevel.spec.luau`, `tests/Rules/VoteTally.spec.luau`

**Interfaces (produce):**
- **`RunLevel`:**
  - `RunLevel.MaxLevel = 18`
  - `RunLevel.TreePointsPerCharacterLevel = 8`
  - `RunLevel.XpForNextLevel(level): number` (`100 + 50 × (level − 1)`)
  - `RunLevel.New(): { level, xp, abilityRanks = {0,0,0}, bleedLevel = 1 }`
  - `RunLevel.AddXp(state, amount): number`: niveles ganados; con el tope, la XP queda en 0.
  - Los puntos son `Progression.PointsAvailable(state)` y los gastos, `Progression.TryUpgradeAbility/TryUpgradeBleed` sobre `state`.
- **`VoteTally`:** clase con `new()`, `Toggle(key)`, `Set(key, on)`, `Has(key)`, `Remove(key)`, `Clear()`, `Count(eligible: {any}): number` (solo cuenta a los elegibles) y `Complete(eligible): boolean` (true si hay al menos 1 elegible y votaron todos).

- [ ] Tests:
  - `XpForNextLevel(1) == 100` y `XpForNextLevel(6) == 350`;
  - `AddXp(New(), 250)`: nivel 3 y 0 de XP (100 + 150);
  - con el tope, la XP se descarta;
  - `PointsAvailable(New()) == 1`;
  - con el nivel 1, Q sube a 1 y una segunda vez da "LevelTooLow" (`RankCapForLevel`);
  - la definitiva en el nivel 5 da "LevelTooLow" y en el 6 sube;
  - `VoteTally`: 2 de 3 no completa, 3 de 3 sí; quitar a uno que no votó completa con 2; `Toggle` quita; la lista vacía no completa.
- [ ] Verlos fallar → implementar → en verde.

### Task 2: Fases y votos en `RoundService`

**Files:** modify `src/Server/Round/RoundService.luau` y `src/Shared/Net/Remotes.luau` (`VoteStart` y `VoteReady`).

**Interfaces (produce):**
- `RoundService.IsBreak(): boolean`
- `RoundService.Phase(): string`
- la señal `RoundService.RoundCleared(round)`
- atributos de `workspace`: `Fase`, `PausaTermina`, `Votos` y `VotosNecesarios`; atributo de cada jugador: `Voto`.

- [ ] `Waiting` ya no avanza solo: avanza con `VoteTally.Complete(todos los jugadores con perfil)` → `Countdown` (3 s) → ronda 1.
- [ ] `BetweenRounds = 20`; en `Break`, `Complete(jugadores de pie)` adelanta el timer a 0.
- [ ] `restart()` → `Waiting` (no `Countdown`), y borra los votos.
- [ ] `roundCleared` dispara `RoundCleared(round)`.
- [ ] Los votos se borran al cambiar de fase y al irse un jugador (`PlayerRemoving`).
- [ ] Con un jugador caído, el de pie solo completa la votación de la pausa.

### Task 3: Progreso de la partida y rangos en los kits

**Files:**
- Create: `src/Server/Run/RunProgress.luau`
- Modify: `src/Server/Combat/PlayerCombat.luau`, `Kits/{Common,Alucard,Guts,Frieren}.luau`, `src/Shared/Net/Remotes.luau` (`SpendAbilityPoint`)

**Interfaces (produce):**
- `RunProgress.Get(player): RunState`
- `RunProgress.AddXp(player, amount)`
- `RunProgress.TrySpend(player, target): boolean`
- `RunProgress.ResetAll()`
- `RunProgress.Reset(player)`
- la señal `RunProgress.RanksChanged(player)` y `RunProgress.XpGained(player, amount)` (la usa `CharacterXp`)
- atributos: `NivelPartida`, `XpPartida`, `XpPartidaSiguiente`, `PuntosPartida` y `NivelSangrado`.
- **Kits:** `kit:SetRanks(ranks, bleedLevel)`. En Frieren, el rayo conserva el enfriamiento del bastón.
- **`PlayerCombat`:** `ranksOf` sale del `RunProgress` del jugador (más `RangosDePrueba` en Studio al crear el estado de la partida); `onSelect` (C) llama a `RunProgress.Reset(player)`.

- [ ] Muertes (`EnemyService.Died`, `def.xpReward`) y `RoundCleared` (`WaveBonusXp`) dan XP a los de pie (`PlayerCombat.Standing`).
- [ ] `SpendAbilityPoint`: valida el tipo, que la fase no sea `Over`, que esté de pie y que sea un slot de 1 a 3 o "bleed" (solo si el personaje sangra, `CharacterDefinition.AppliesBleed`); llama a `Progression.TryUpgradeAbility(state, slot, kind)` / `TryUpgradeBleed`, y después a `RanksChanged`.
- [ ] `SetRanks`: `AbilityCharges:SetRecharge(CooldownAt(ability, max(1, rank)))` en cada slot (Frieren: el rayo con el valor del bastón); Alucard `_bleedCap`; la definitiva usa el rango nuevo en el próximo uso.
- [ ] Al reiniciar, `RunProgress.ResetAll()` antes de rehacer los kits.

### Task 4: XP permanente, puntos de árbol y resumen

**Files:** create `src/Server/Progress/CharacterXp.luau`; modify `src/Server/Main.server.luau`.

- [ ] Por cada `RunProgress.XpGained(player, amount)`:
  - `Progression.AddXp(perfil.characters[personaje], amount)`;
  - por cada nivel ganado, `SkillTreeRules.AddPointsCapped(árbol, save, 8, prestigio)` (prestigio: `PrestigeRules` con `perfil.prestigeNodes`, o 0 si no hay forma sencilla, como ruling);
  - atributos: `NivelPersonaje`, `XpPersonaje` y `PuntosArbol`;
  - el aviso al subir: el atributo `SubioNivelPersonaje` con un contador.
- [ ] Datos para el resumen por jugador: nivel del personaje al empezar la partida y ahora, puntos de árbol ganados, nivel de partida y XP ganada → `SetSummaryExtras`.

### Task 5: Mejoras de arma solo en la pausa

**Files:**
- Rename: `src/Server/Economy/UpgradeStation.luau` → `WeaponUpgrades.luau` (sin la distancia: `RoundService.IsBreak()`)
- Mapa: borrar `BLOCKOUT_EstacionMejoras` y hacer `save_place`.

- [ ] Las mismas validaciones del proyecto 1, menos la estación y más la pausa.

### Task 6: Cliente

**Files:**
- Create: `src/Client/UI/TopBar.luau`, `UpgradePanel.luau`, `LevelHud.luau`, `Toasts.luau`
- Delete: `src/Client/UI/UpgradeMenu.luau`
- Modify: `Input.luau` (`Input.IsModifierHeld()`: LeftControl, RightControl o ButtonL1), `Combat.luau` (con el modificador, Ability1-3 → `SpendAbilityPoint`), `RunSummary.luau` (filas nuevas), `Main.client.luau` y `DebugHud.luau` (quitar las líneas que ya muestran los HUD nuevos).

- [ ] **`TopBar`:**
  - según `Fase`: "Esperando · [Empezar partida v/n]", "Empieza en N", "Siguiente oleada · N s · [Listo v/n]";
  - el botón "Mejoras" en la espera y en la pausa;
  - el botón muestra "(votaste)" si el `Voto` del jugador es true.
- [ ] **`UpgradePanel`:**
  - se abre solo al entrar en la pausa y en la espera, y se cierra solo en `Ronda` / `TiempoExtra` / `Fin`;
  - **Habilidades:** nombre, "Rango r/max", "hasta X con el nivel N" y "+1"; sangrado si `AppliesBleed`;
  - **Arma:** las columnas del proyecto 1, solo con `Fase == "Pausa"`.
- [ ] **`LevelHud`:**
  - "Nivel N", barra de XP y "+P puntos";
  - Q, E y F con su rango y un "+" táctil o con clic, si `CanUpgradeAbility` da "None" (se calcula en el cliente con `Progression`, para mostrarlo; el servidor vuelve a validar);
  - en el celular, los "+" se ponen encima de los botones táctiles Q, E y F de `Input` (`ControlesTactiles`).
- [ ] **`Toasts`:** "¡Nivel N! +1 punto" al cambiar `NivelPartida`, y "<Personaje> sube al nivel N · +8 puntos de árbol" al cambiar `NivelPersonaje` (salvo el primer valor).

### Task 7: Play y documentación

- [ ] **Play:**
  - la espera no avanza sola y "Empezar" funciona;
  - las habilidades empiezan bloqueadas y se desbloquean con el punto del nivel 1;
  - Ctrl+Q (petición forzada) en plena ronda sube Q;
  - la XP sube el nivel;
  - la pausa dura 20 s y "Listo" la salta;
  - el panel aparece en la pausa y compra el arma, y en plena ronda `BuyUpgrade` se rechaza;
  - el nivel permanente y `PuntosArbol` suben;
  - el resumen tiene las filas nuevas.
- [ ] Capturas de la barra de arriba, del panel y del HUD de nivel.
- [ ] El plan de migración y D70, y los comandos de commit.
