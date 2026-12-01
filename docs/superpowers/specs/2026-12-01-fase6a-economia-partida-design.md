# Fase 6, proyecto 1: economía de la partida (diseño)

**Fecha:** 2026-12-01 · **Estado:** propuesto, falta la aprobación del usuario
**Plan:** `../la primera nunca se olvida/docs/PLAN_MIGRACION_ROBLOX.md`, fase 6. Es el primero de cuatro proyectos
(1 economía de la partida → 2 progresión permanente → 3 árboles → 4 selección de personaje), en ese orden, elegido por
el usuario el 2026-12-01.

## 1. Para qué

Que una partida "pague" y tenga decisiones dentro: matar da **oro**, y el oro se gasta en **mejorar el arma** en una
estación junto al portón. Al terminar, un **resumen** dice cómo fue. Es también el primer trabajo con **UI de verdad**
(Fusion): lo que se arme aquí (tema, botones, navegación con mando, celular) lo reusan los proyectos 2 a 4.

## 2. Objetivos

1. **Oro por matar (opción a del usuario):** cada enemigo que muere da su `moneyReward` (normal 10, tanque 30, jefes 400...) **a todos los jugadores de pie** de la partida, completo. Los caídos no cobran esa muerte.
2. **El oro es de la partida (D55, D65):** empieza en 0, se pierde al terminar y no va en el perfil. Al reiniciar tras el Game Over vuelve a 0 y las mejoras a nivel 0.
3. **Estación de mejoras junto al portón, usable en cualquier momento (opción a del usuario):**
   - Es una pieza del mapa con un `ProximityPrompt` ("Mejorar arma"), que funciona con teclado, mando y táctil.
   - Abre un menú con las mejoras del arma del personaje, con los nombres y fórmulas de Unity (`WeaponDefinition.UpgradeLabel`):
     - Alucard (pistola): Cadencia, Recarga, Daño y Sangrado;
     - Guts (espada): Cadencia, Aturdir y Daño;
     - Frieren (bastón): Cadencia, Maná y Poder.
   - Precio de cada nivel con `UpgradeStat.PriceAt` y tope `maxLevel`, como en el asset.
   - Cada jugador mejora su propia arma con su propio oro.
4. **Las mejoras cambian el arma de verdad** (como `WeaponState` de Unity):
   - **Pistola:** cadencia y recarga del `PistolState`; daño de la bala (y con él, el del Disparo pesado y el de cada pila de sangrado); pilas por impacto (`BleedPerHitAt`).
   - **Espada:** intervalo entre golpes; probabilidad de aturdir (`StunChanceAt` con el nivel de "Aturdir"); daño (y con él, el de la llamarada y la salva).
   - **Bastón:**
     - cadencia del disparo básico;
     - regeneración de maná (`ManaRegenAt`) y enfriamiento del rayo (`AbilityCooldownAt`), los dos con el nivel de "Maná";
     - daño del disparo, del Zoltraak y del rayo, con el nivel de "Poder".
   - Se aplican en caliente, sin vaciar el maná ni los cargadores (como `BuyUpgrade` de Unity).
5. **Resumen de la partida en el Game Over:** reemplaza al texto "GAME OVER" del HUD de prueba. Para cada jugador, lo suyo:
   - ronda alcanzada (y el tiempo extra, si hubo);
   - duración de la partida;
   - enemigos que murieron (de todo el equipo);
   - oro ganado;
   - mejoras compradas.

   Las filas de XP y niveles llegan con el proyecto 2. Con Enter, o con el botón "Reiniciar", se reinicia como hoy.
6. **HUD de oro:** el oro actual arriba, con un "+10" breve cada vez que entra (lo que en Unity era `FloatingTextManager`, que en Roblox queda solo para el dinero).
7. **Base de la UI con Fusion 0.3** (`Client/UI/`), que reusan los proyectos 2 a 4:
   - un tema sobrio y oscuro (sección 12 del plan);
   - componentes chicos (panel, botón, etiqueta, fila);
   - escala para pantallas chicas;
   - zona segura del celular;
   - navegación con mando (selección inicial y B para cerrar);
   - mientras un menú está abierto, el ratón se suelta y el juego no dispara.

## 3. Fuera de este proyecto (a propósito)

- **XP, nivel, puntos, rangos y sangrado del personaje:** proyecto 2. El oro y la XP ya quedaron decididos (opción a) y la XP se reparte igual, pero se programa allí.
- **Árboles y prestigio:** proyecto 3. **Selección de personaje:** proyecto 4.
- **Trampas, paredes u otras compras de partida** (D55 pendiente): solo las mejoras de arma que ya existen en Unity.
- **Pantalla de MVP cooperativa** (sección 11.1 del plan): el resumen es por jugador, sin comparar.
- **Recompensas permanentes al terminar** (Gemas, Monedas, D62): van con la economía permanente.
- Sonidos, animaciones de la UI más allá de un aparecer simple, e iconos (texto por ahora).

## 4. Restricciones

- El código va solo por archivos. La **pieza de la estación** es parte del mapa: se construye en Studio con el MCP dentro de `workspace.Blockout` (`BLOCKOUT_EstacionMejoras`) y se guarda la place.
- **El servidor decide todo:**
  - el oro vive en el servidor (atributo `Oro` del jugador, solo de lectura para el cliente);
  - el cliente pide `BuyUpgrade(kind)` y el servidor valida:
    - el tipo;
    - que el arma tenga esa mejora (Sangrado solo si `AppliesBleed`);
    - que no esté al tope;
    - que alcance el oro;
    - que el jugador esté de pie y a no más de la distancia del prompt (+4 studs de margen) de la estación.
  - Con un tope de peticiones.
- Los números salen de `GameData` (`moneyReward`, `fireRateUpgrade`, etc.), sin cambiarlos.
- **Fusion 0.3.0** (ya está en `Packages`). Nada de la UI en `Shared/`.
- Celular: botones de al menos 44 px de alto, escalados con la pantalla; el menú entra en 800×360 sin cortarse.

## 5. Enfoques considerados

| Opción | Cómo | A favor | En contra |
|---|---|---|---|
| **Fusion (la del plan, elegida)** | Estado reactivo (`Value`, `Computed`) que redibuja solo lo que cambia | Lo decide el plan (6.6); los menús de los proyectos 2-4 son grandes y cambian mucho de estado | Hay que aprender la API 0.3 (`scope:New`, `scope:Value`) |
| Instancias a mano | Crear y actualizar `Frame`s como el HUD de prueba | Cero dependencias | Con el árbol de habilidades (proyecto 3) se vuelve inmanejable |
| React-lua (Roact) | Componentes estilo React | Popular | No es lo que eligió el plan; más pesado para menús chicos |

Para el oro y las mejoras en el servidor hay **una sola forma sensata**: el nivel de cada mejora vive en el kit del jugador (`kit:Upgrade(kind)`), porque cada kit ya calcula su daño, su cadencia y su maná. Guardarlos en otro lado obligaría a que el kit los vaya a buscar en cada disparo.

## 6. Diseño

### 6.1 Servidor

- **`Server/Economy/Gold.luau`:**
  - guarda el oro de cada jugador (atributo `Oro`) y lo que ganó en la partida;
  - escucha `EnemyService.Died` y suma `def.moneyReward` a cada jugador de pie;
  - `Gold.TrySpend(player, amount): boolean`;
  - `Gold.ResetAll()` al reiniciar.
- **Niveles de mejora en los kits:**
  - `Kits/Common.WeaponLevel` deja de ser fijo: cada kit guarda `_levels = { FireRate = 0, Reload = 0, Damage = 0, Bleed = 0 }`.
  - Funciones nuevas de la interfaz de kit: `kit:Weapon()` (la definición), `kit:UpgradeLevel(kind)` y `kit:Upgrade(kind)`.
  - `kit:Upgrade(kind)` sube el nivel y rehace lo que depende de él, sin vaciar maná ni cargadores:
    - **Alucard:** `PistolState` con la cadencia y la recarga nuevas, conservando las balas; daño; daño por pila de sangrado; pilas por impacto.
    - **Guts:** daño de la espada y probabilidad de aturdir; la cadencia se lee en cada golpe.
    - **Frieren:** daño del disparo, del Zoltraak y del rayo; regeneración del maná (`ManaPool:Configure`, sin rellenar); enfriamiento del rayo (`AbilityCharges:Configure` conserva la recarga en curso, o se agrega una función que solo cambie el tiempo).
- **`Server/Economy/UpgradeStation.luau`:**
  - busca `workspace.Blockout.BLOCKOUT_EstacionMejoras` y su `ProximityPrompt`;
  - atiende `BuyUpgrade` con las validaciones de la sección 4;
  - cobra con `Gold.TrySpend` y llama a `kit:Upgrade`;
  - cuenta las mejoras compradas para el resumen.
  
  Si la pieza no existe en el mapa, avisa una vez en la consola y no hace nada.
- **Resumen:** al llegar el Game Over (`RoundService.GameOver`), el servidor publica en cada jugador el atributo `Resumen` (texto JSON con ronda, tiempo extra, duración, muertes del equipo, oro ganado y mejoras). El tiempo de la partida lo cuenta `RoundService` desde el inicio de la ronda 1. `RunStats` de `Shared` tiene la forma de Unity; se usa donde encaje.
- **Remotes:** `BuyUpgrade(kind: string)`.

### 6.2 Cliente (`Client/UI/`, Fusion)

- **`UI/Theme.luau`:** colores (fondo casi negro translúcido, texto claro, oro en ámbar, deshabilitado en gris), fuentes (`GothamMedium`/`GothamBold`), tamaños y espaciados.
- **`UI/Components/`:** `Panel`, `Button` (con estado deshabilitado y `Selectable` para el mando), `Label` y `Row`.
- **`UI/Root.luau`:** un `ScreenGui` con `IgnoreGuiInset` falso y `SafeAreaCompatibility`, un `UIScale` según el alto de la pantalla y la pila de menús abiertos. Con un menú abierto:
  - se suelta el ratón (lo coordina `CameraController`, que deja de forzar `LockCenter`);
  - `Combat` no pasa la entrada a los kits;
  - B o Escape cierran el menú de arriba.
- **`UI/GoldHud.luau`:** el oro arriba a la derecha, con un "+N" que sube y se desvanece en 0,6 s.
- **`UI/UpgradeMenu.luau`:**
  - se abre con el `ProximityPrompt` de la estación (`ProximityPromptService.PromptTriggered` del cliente) y se cierra al alejarse;
  - una columna por mejora;
  - el botón muestra el precio, o "MÁX" en el tope, y queda deshabilitado si no alcanza el oro;
  - al abrirse, la selección del mando va a la primera columna.
- **`UI/RunSummary.luau`:** reemplaza al texto "GAME OVER" del HUD de prueba. Muestra las filas del atributo `Resumen` y el botón "Reiniciar (Enter)".
- **`DebugHud`:** se le quitan las líneas que pasan a la UI nueva (oro y Game Over); el resto sigue como HUD de prueba hasta el proyecto 2.

Boceto del menú de mejoras (Alucard):

```
┌──────────────────────── MEJORAR ARMA ─────────────────── ✕ ┐
│  Pistolas                                       Oro  340   │
│                                                            │
│  CADENCIA      RECARGA       DAÑO          SANGRADO        │
│  Nivel 1/5     Nivel 0/5     Nivel 2/10    Nivel 0/10      │
│  0,23 → 0,21 s 1,50 → 1,35 s 10 → 12       1 → 2 pilas     │
│  [  150  ]     [  100  ]     [  200  ]     [  600  ]       │
│                                                            │
│                 B / Esc: cerrar                            │
└────────────────────────────────────────────────────────────┘
```

Boceto del resumen:

```
            LA BASE HA CAÍDO
     Normal · zona_vampiro · ronda 7

  Duración                         6:42
  Enemigos derrotados (equipo)      312
  Oro ganado                      3.140
  Mejoras compradas                   9

          [ Reiniciar (Enter) ]
```

### 6.3 Mapa

En Studio, con `execute_luau`:
- un bloque oscuro de ~4×4×3 studs junto al portón, a un costado del camino de la horda, con un `ProximityPrompt` (`ActionText` "Mejorar arma", `ObjectText` "Estación", `MaxActivationDistance` 10, `RequiresLineOfSight` falso);
- se guarda la place con `save_place`.

## 7. Cómo se verifica

1. **Tests primero:** de lo puro que se agregue en `Shared` (por ejemplo, el oro de cada muerte para N jugadores, o la etiqueta "antes → después" de cada mejora con los números del asset). Los de `UpgradeStat`/`WeaponDefinition` ya existen.
2. `bash scripts/verificar.sh` y `RunTests` (los 628 de ahora siguen en verde).
3. **Play:**
   - matar da oro;
   - la estación abre el menú y comprar descuenta el oro;
   - el arma cambia: menos tiempo entre disparos (atributos y comportamiento), más daño y más maná por segundo;
   - no se compra sin oro, en el tope ni lejos de la estación (petición forzada por código);
   - el Game Over muestra el resumen;
   - al reiniciar, el oro y los niveles vuelven a 0;
   - captura de pantalla del menú y del resumen en 1920×1080 y en un tamaño de celular (Device Emulator o un `ViewportSize` chico).
4. Lo que queda para el usuario: navegación real con mando y con el dedo.

## 8. Lo que queda a criterio del constructor

- El reparto de archivos dentro de `Client/UI/` y si `Gold` y `UpgradeStation` van juntos.
- Si el "+N" del oro se agrupa cuando entran muchas muertes juntas (por ejemplo, sumar lo que entra en 0,2 s).
- Colores exactos dentro de "sobrio y oscuro".
- Cómo calcula `RoundService` la duración, si con `os.clock()` o con la hora del servidor.

## 9. Decisiones de esta conversación

- **Orden de la fase 6:** 1 economía → 2 progresión → 3 árboles → 4 selección (usuario, 2026-12-01).
- **Oro y XP:** cada muerte da el oro y la XP completos a todos los jugadores de pie (opción a, usuario).
- **Estación:** junto al portón y usable en cualquier momento (opción a, usuario).
- **Decisiones de Claude:**
  - los caídos no cobran las muertes mientras están caídos;
  - la estación es una pieza del mapa con `ProximityPrompt`;
  - el resumen es por jugador, sin MVP;
  - el oro va en un atributo del jugador;
  - la UI es Fusion con tema oscuro;
  - las mejoras se aplican en caliente sin vaciar maná ni cargadores.
