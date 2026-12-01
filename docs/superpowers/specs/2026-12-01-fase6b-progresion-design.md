# Fase 6, proyecto 2: progresión de la partida y permanente, y el ritmo de las rondas (diseño)

**Fecha:** 2026-12-01 · **Estado:** propuesto, falta la aprobación del usuario
**Viene de:** el proyecto 1 (`2026-12-01-fase6a-economia-partida-design.md`), que este diseño **modifica**: la estación de
mejoras se quita y las mejoras de arma pasan a un panel en pantalla durante la pausa.

## 1. Para qué

Que cada partida tenga su propia curva de poder, como una partida de League of Legends: empiezas sin habilidades,
subes de nivel matando, y en cada pausa eliges qué mejorar (habilidades con los puntos de nivel y el arma con el oro).
Lo permanente es el **nivel del personaje**, que da **puntos para el árbol** (proyecto 3). El ritmo lo pone el grupo:
la partida empieza cuando todos quieren, y entre rondas hay una pausa de 20 s que se salta si todos están listos.

## 2. Las tres capas de mejora (decisiones del usuario, 2026-12-01)

| Capa | Qué es | Con qué se paga | Cuándo se usa | Dura |
|---|---|---|---|---|
| **Arma** | Cadencia, Recarga/Aturdir/Maná, Daño/Poder, Sangrado (pilas) | Oro de la partida | **Solo en la pausa entre rondas**, en un panel en pantalla | La partida |
| **Habilidades** (nueva) | Desbloquear y subir Q, E y F (y el nivel de sangrado de Alucard) | **Puntos de nivel de partida** (1 por nivel, estilo LoL) | **En cualquier momento** (usuario): en plena ronda con Ctrl+Q/E/F, L1 + botón en el mando, o el "+" sobre el botón en el celular; y en el panel de la pausa | La partida |
| **Árbol** | Los nodos del árbol de cada personaje (proyecto 3) | **Puntos de árbol**, que da el **nivel permanente** del personaje | Fuera de la partida (proyecto 3) | Siempre |

Después llegarán, fuera de la partida, el prestigio o los dupes (D65), las skins (D56) y los artefactos (D58).

## 3. Objetivos

1. **Inicio por votación:** al entrar, la partida no empieza sola. Arriba al centro aparece **"Empezar partida (votos/jugadores)"**.
   - Cuando votan **todos** los jugadores del servidor, empieza la cuenta atrás de 3 s y la ronda 1. Jugando solo, al pulsarlo.
   - Mientras no empiece, se puede gastar el primer punto de habilidad y cambiar de personaje con C.
2. **Pausa entre rondas de 20 s** (antes era de 5).
   - Arriba al centro: **"Siguiente oleada · 14"** con el botón **"Listo (votos/jugadores)"**.
   - Si votan **todos** los jugadores **de pie**, la ronda empieza enseguida. Si no, al llegar a 0.
   - En el tiempo extra y en Endless es igual (solo cambia qué ronda viene).
3. **Panel de la pausa**, que aparece solo al empezar la pausa (y antes de empezar la partida) y se puede cerrar y volver a abrir con el botón **"Mejoras"** de arriba:
   - **Habilidades:** Q, E y F con su rango ("Rango 2/5"), el tope que permite el nivel ("hasta rango 3 en nivel 6") y el botón "+1 (1 punto)"; en Alucard, también el nivel de sangrado. Arriba: "Nivel de partida 7 · 2 puntos".
   - **Arma:** las mejoras del proyecto 1 (mismas columnas, precios y validaciones), **solo en la pausa**; antes de empezar no se muestran (el oro está en 0).
   - Al empezar la ronda se cierra solo; en plena ronda no se puede abrir.
4. **Subir habilidades en plena ronda (estilo LoL, pedido del usuario):**
   - **Teclado:** Ctrl+Q, Ctrl+E y Ctrl+F suben esa habilidad (sin lanzarla).
   - **Mando:** mantener **L1** y pulsar el botón de la habilidad.
   - **Celular:** encima de cada botón táctil de Q, E y F aparece un **"+"** cuando hay un punto y esa habilidad se puede subir; tocarlo la sube.
   - **En PC**, el HUD muestra la misma marca "+" junto a cada habilidad que se puede subir, y la pista "Ctrl+Q/E/F: mejorar".
   - **El sangrado de Alucard** se sube solo desde el panel (no tiene tecla).
5. **Nivel de partida (estilo LoL):**
   - **Empieza en 1** con **todas las habilidades en rango 0** (bloqueadas) y 1 punto para gastar.
   - Cada muerte da su `xpReward` (normal 10...) a todos los de pie (opción a del proyecto 1).
   - Cada ronda superada da `Progression.WaveBonusXp(ronda)` a todos los de pie.
   - Cada nivel da **1 punto**.
   - Reglas de `Progression`: rangos normales hasta 5 con tope `ceil(nivel / 2)`; la definitiva, rangos 1 a 3 en los niveles 6, 12 y 18; el sangrado de Alucard, hasta 15.
   - Todo vuelve a 0 al reiniciar.
6. **Nivel permanente del personaje:**
   - La misma XP de la partida suma también al nivel permanente del personaje que se está usando (`characters[id].xp/level`, curva de Unity `100 × nivel^1,5`, tope 30).
   - Cada nivel permanente da **puntos de árbol** (`skillPoints`, con tope en lo que falta comprar, `SkillTreeRules.AddPointsCapped`).
   - Se guarda con ProfileStore como ya está. El árbol en sí (verlo y gastar los puntos) es el proyecto 3.
7. **Aviso al subir de nivel:** "¡Nivel 4! +1 punto" (partida) y "Guts sube al nivel 7 · +8 puntos de árbol" (permanente), unos segundos arriba.
8. **HUD:** nivel de partida y barra de XP abajo al centro; puntos sin gastar resaltados; Q, E y F con su rango y la marca "+" (ver el punto 4).
9. **Resumen del Game Over (proyecto 1)** con filas nuevas:
   - nivel de partida alcanzado;
   - XP ganada;
   - nivel del personaje ("sube del nivel 4 al 6", `RunStats.Format.Level`);
   - puntos de árbol ganados.

## 4. Números propuestos (provisionales, se ajustan jugando)

- **Curva del nivel de partida:** `100 + 50 × (nivel − 1)` de XP para pasar al siguiente, con tope en el nivel 18 (el de la definitiva 3).
  - **Por qué:** una partida Normal de 15 rondas da unas 7.000-8.500 de XP (unos 700 enemigos de 10-30 de XP, más los extras de ronda). Con esta curva se llega al nivel 6 hacia la ronda 3 o 4 y al 18 cerca del jefe principal.
  - La curva permanente de Unity (`100 × nivel^1,5`) dejaría el nivel de partida en 8 al final: la definitiva 2 no llegaría nunca.
- **Puntos de árbol por nivel permanente:** **8**. Del nivel 1 al 30 son 232 puntos: casi el árbol entero de Alucard (236), sin completar el de Guts (252) y completando el de Frieren hacia el nivel 20 (151). Llegar al nivel 30 lleva unas 23 partidas Normal completas.
- **Pausa:** 20 s. **Cuenta atrás tras "Empezar":** 3 s.

## 5. Fuera de este proyecto

- **La ventana del árbol y sus efectos:** proyecto 3. Aquí solo se ganan y se guardan los puntos.
- **El nivel de la cuenta** (D54): pendiente.
- **Los materiales de D57.**
- **La selección de personaje** (proyecto 4): sigue la tecla C antes de empezar o en el Game Over.
- **Entrar a una partida ya empezada:** hoy no hay base; quien entra tarde vota igual, y su nivel de partida empieza en 1.

## 6. Restricciones

- **Los rangos del perfil** (`abilityRanks`, `bleedLevel`) **dejan de usarse:** los rangos son de la partida. No se borran ni cambia la versión del perfil; quedan sin uso hasta decidir si se limpian en una migración. `workspace.RangosDePrueba` (solo Studio) sigue sirviendo: fija los rangos de la partida al empezar.
- **El servidor decide:**
  - los votos (uno por jugador, se borran al empezar la ronda);
  - la XP, los niveles y los puntos;
  - las compras:
    - `SpendAbilityPoint(slot | "bleed")` se valida con `Progression.CanUpgradeAbility/CanUpgradeBleed` sobre el estado de la partida, **en cualquier fase** salvo el Game Over;
    - `BuyUpgrade(kind)` solo en la pausa;
    - las dos piden estar de pie y tienen tope de peticiones.
- **Subir un rango rehace la habilidad en el kit sin perder lo que está en curso:** la carga que se está recargando sigue recargando; el enfriamiento nuevo se aplica a las siguientes (`AbilityCharges:SetRecharge`).
- **La estación del portón se quita** (del mapa y del código). **No hay más estaciones.**
- La UI sigue la base del proyecto 1 (Fusion, tema oscuro, escala para celular, mando).

## 7. Enfoques considerados

| Opción | A favor | En contra |
|---|---|---|
| **Estado de partida en un módulo nuevo `Server/Run/RunProgress`** (nivel, XP, puntos y rangos de la partida por jugador), que los kits leen al crearse y cuando cambia (elegido) | Los kits siguen sin saber de XP; separa lo de la partida (se reinicia) de lo permanente (perfil) | Un módulo más que conectar |
| Guardar los rangos de partida dentro de cada kit | Menos archivos | Cambiar de personaje o reiniciar mezcla dos responsabilidades en el kit; la XP no tiene que ver con el arma |
| Escribir los rangos de la partida en el perfil y borrarlos al terminar | Reusa `abilityRanks` tal cual | Un servidor que se cae deja rangos de partida guardados para siempre; ProfileStore no está para estado de partida |

El ritmo (votos, pausa de 20 s, cuenta atrás) va en **`RoundService`**, que ya es el dueño de los estados `Waiting`, `Countdown` y `Break`. El estado `Waiting` pasa a esperar la votación en vez de arrancar solo.

## 8. Diseño

### 8.1 Servidor

- **`RoundService`:**
  - **`Waiting`:** espera la votación de **todos** los jugadores (`Remotes.VoteStart`) → `Countdown` de 3 s → ronda 1.
  - **`Break`:** dura `RoundService.BetweenRounds = 20`; la votación de **todos los de pie** (`Remotes.VoteReady`) la termina antes.
  - **Atributos de `workspace`:** `Fase` ("Espera", "CuentaAtras", "Ronda", "Pausa", "TiempoExtra", "Fin"), `PausaTermina` (hora del servidor), `Votos` y `VotosNecesarios`.
  - Cada jugador tiene el atributo `Voto` (bool).
  - Al reiniciar, vuelve a `Waiting` (ya no a `Countdown`).
- **`Server/Run/RunProgress.luau`:**
  - por jugador: `level`, `xp`, `abilityRanks {0,0,0}`, `bleedLevel 1` y `points`; usa las reglas de `Progression` sobre esa tabla, con la curva de partida de la sección 4;
  - gana la XP de cada muerte (`xpReward`) y de cada ronda superada (`WaveBonusXp`), a los de pie;
  - **atributos:** `NivelPartida`, `XpPartida`, `XpPartidaSiguiente`, `PuntosPartida`, `RangoN` (los publica el kit como hoy, ahora desde aquí) y `NivelSangrado`;
  - `RunProgress.TrySpend(player, slot | "bleed")`: lo valida `Progression` con el nivel de partida;
  - la señal `RunProgress.RanksChanged(player)`, que `PlayerCombat` usa para avisar al kit (`kit:SetRanks(ranks, bleedLevel)`).
- **Kits:**
  - `Kit.new(player, ranks, bleedLevel)` sigue igual, pero `ranks` viene de `RunProgress` (rango 0 = bloqueada);
  - `kit:SetRanks(ranks, bleedLevel)` rehace los enfriamientos con `SetRecharge`, sin llenar ni vaciar cargas (la definitiva de Alucard toma el rango nuevo en el próximo uso);
  - el sangrado de Alucard: `_bleedCap` según `bleedLevel`.
- **Permanente (`Server/Progress/CharacterXp.luau`):**
  - la XP que gana el jugador en la partida suma también a `PlayerData.Get(player).characters[personaje]` con `Progression.AddXp` (curva de Unity);
  - cada nivel nuevo suma **8** puntos con `SkillTreeRules.AddPointsCapped`;
  - atributos: `NivelPersonaje`, `XpPersonaje` y `PuntosArbol`.
  - **Al cambiar de personaje, lo ganado ya quedó en el anterior.**
- **`UpgradeStation` → `Server/Economy/WeaponUpgrades.luau`:** las mismas validaciones, pero en vez de la distancia a la estación, **`RoundService.IsBreak()`**. Se borra la pieza `BLOCKOUT_EstacionMejoras` del mapa y se guarda la place.
- **Resumen:** `RoundService.SetSummaryExtras` agrega `runLevel`, `xp`, `charLevelFrom`, `charLevelTo` y `treePoints`.

### 8.2 Cliente (`Client/UI/`)

- **`TopBar.luau`:** arriba al centro, según `Fase`:
  - "Esperando jugadores · [Empezar partida 0/2]";
  - "Ronda 3 en 2…";
  - "Siguiente oleada · 14 s · [Listo 1/2]";
  - el botón **"Mejoras"**, en la espera y en la pausa.

  El botón cambia a "Listo (votaste)" al votar (sin símbolos que la fuente no tenga) (un segundo toque quita el voto).
- **`UpgradePanel.luau`** (reemplaza a `UpgradeMenu`): dos secciones, Habilidades y Arma (la segunda solo en la pausa). Se abre solo al empezar la pausa o la espera, y se cierra solo al empezar la ronda.
- **`LevelHud.luau`:** abajo al centro, "Nivel 7" y una barra de XP de partida; si hay puntos sin gastar, "+2 puntos" resaltado. Al lado, Q, E y F con su rango y un botón "+" sobre cada una que se pueda subir; en el celular, los "+" van pegados encima de los botones táctiles de `Input`.
- **`Input`/`Combat`:** con Ctrl (o L1) apretado, Q/E/F mandan `SpendAbilityPoint(slot)` en vez de lanzar la habilidad.
- **`Toasts.luau`:** los avisos de subir de nivel.
- **`RunSummary`:** las filas nuevas.

Boceto de la pausa (Alucard):

```
              Siguiente oleada · 14 s     [ Listo 1/2 ]   [ Mejoras ]

┌──────────────────────────── MEJORAS ─────────────────────────── × ┐
│ HABILIDADES · Nivel de partida 7 · 2 puntos                        │
│  Q Disparo pesado  Rango 2/5 (hasta 4)        [ +1 ]               │
│  E Niebla          Rango 1/5 (hasta 4)        [ +1 ]               │
│  F Definitiva      Rango 1/3 (rango 2 en nv 12) [ — ]              │
│  Sangrado          Nivel 2/15                 [ +1 ]               │
│ ARMA · Pistolas · Oro 340                                          │
│  CADENCIA        RECARGA        DAÑO          SANGRADO             │
│  0,20 → 0,18 s   1,50 → 1,35 s  13 → 16       1 → 2 pilas          │
│  [ 100 ]         [ 100 ]        [ 225 ]       [ 600 ]              │
└────────────────────────────────────────────────────────────────────┘
                          ▓▓▓▓▓▓▓░░░░ Nivel 7
```

## 9. Cómo se verifica

1. **Tests primero:**
   - la curva de partida;
   - el gasto de puntos con el nivel de partida (reusa `Progression`);
   - las votaciones: todos los votos de N jugadores, el voto que se quita y el jugador que se va;
   - los puntos de árbol por nivel con tope.
2. `verificar.sh` y `RunTests`.
3. **Play:**
   - la partida no empieza sola y empieza al votar;
   - Q/E/F empiezan bloqueadas y el primer punto desbloquea una;
   - matar sube el nivel de partida;
   - la pausa dura 20 s y "Listo" la salta;
   - el panel aparece en la pausa, compra el arma y sube habilidades, y se cierra al empezar la ronda;
   - en plena ronda se rechaza la compra (petición forzada);
   - el nivel permanente y los puntos de árbol suben;
   - el resumen tiene las filas nuevas;
   - captura del panel y del botón de arriba.

## 10. Lo que queda a criterio del constructor

- La forma exacta del atributo de votos y si la votación vive en `RoundService` o en un módulo chico aparte.
- Cómo se ve la barra de XP.
- Si la curva de partida va en `Progression` (función nueva `RunXpForNextLevel`) o en un módulo `RunLevel`.

## 11. Decisiones de esta conversación

- **Usuario:**
  - botón arriba "Empezar partida";
  - pausa de **20 s** con "Siguiente oleada" y un **"Listo" grupal: todos tienen que pulsarlo** para saltarla;
  - las mejoras de arma **en pantalla y solo en la pausa**, sin mesa;
  - **habilidades desbloqueadas y subidas dentro de la partida, estilo LoL (opción a)**;
  - **el nivel permanente da puntos para el árbol**;
  - **las habilidades también se suben en plena ronda**, con Ctrl+Q/E/F en el teclado y un "+" sobre el botón en el celular, como en LoL.
- **Claude:**
  - para empezar votan **todos** los del servidor; para saltar la pausa, **todos los de pie**;
  - también se gastan puntos de habilidad antes de empezar (el punto del nivel 1);
  - L1 + botón en el mando;
  - el sangrado de Alucard solo desde el panel;
  - la curva de partida es `100 + 50 × (nivel − 1)`, con tope en 18;
  - 8 puntos de árbol por nivel permanente;
  - cuenta atrás de 3 s;
  - los rangos del perfil quedan sin uso, sin migración;
  - la estación se quita.
