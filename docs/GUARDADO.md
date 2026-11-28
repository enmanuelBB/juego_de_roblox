# Guardado de The Last Gate

**Estado: aprobado por el usuario el 2026-11-28 (decisión D65) y programado (bloque 6 de la fase 1).** Las decisiones de diseño están en `notas/DECISIONES.md` del repo de Unity (D53 a D65).

## 1. Cómo se guarda

- **ProfileStore 1.0.3** (`ServerPackages`): bloquea la sesión (un perfil no se puede abrir en dos servidores a la vez, así que no se duplican Gemas al saltar de la base a una partida), reintenta solo, guarda cada cierto tiempo, al salir y al cerrar el servidor.
- **Una clave por jugador:** `player_<UserId>`, y el perfil queda asociado a su UserId. Así, si Roblox pide borrar los datos de un jugador (derecho al olvido), la clave se encuentra por su id.
- **Almacenes separados:** `PlayerData` en el juego publicado y `PlayerData_Studio` en Studio. Sin acceso a la API de datos, ProfileStore trabaja en memoria y no escribe nada real.
- **Al abrir un perfil** (`ProfileLoader.Prepare`): migrar desde versiones viejas → completar con la plantilla → corregir valores imposibles → reinicios diarios y semanales → anotar la entrada.
  - Si el perfil es de una versión **más nueva** que la del servidor (un servidor viejo durante una actualización), no se toca: se cierra la sesión y se le pide al jugador que vuelva a entrar.
- **Antes de cada guardado:** se corrige el perfil y se revisa que se pueda guardar (sin NaN ni infinitos, textos UTF-8 válidos, sin funciones, sin listas con huecos ni tablas mezcladas). Si algo falla, queda un aviso en la consola con la ruta exacta del problema.
- **Solo el servidor escribe.** El cliente pide ("tirar en el gacha", "comprar nodo") y el servidor valida con las reglas de `Shared/Rules` y recién ahí cambia el perfil.
- **Mientras el jugador está dentro** (cada 1 s): suma tiempo jugado (total y del día), gasta los boosts y aplica los reinicios si cambia el día durante la sesión.

## 2. La estructura

La fuente de verdad es `src/Server/Save/ProfileTemplate.luau` (versión 1). Resumen:

| Sección | Contenido |
|---|---|
| `account` | nivel, XP, creación, última entrada, segundos jugados |
| `currency` | `gems` (gacha), `coins` (permanentes), `dupePoints` (D65), `prestigeCoins` |
| `prestigeNodes` | nodos de prestigio comprados (en duda, D65) |
| `characters[id]` | `obtainedAt`, `obtainedBy` (`start`, `mission`, `gacha`, `event`), `level`, `xp`, `abilityRanks` {Q, E, F}, `bleedLevel`, `skillPoints`, `skillNodes`, `dupes` (0 a 4), `skins`, `selectedSkin`, `useAvatar`, `equipment` |
| `selectedCharacter` | personaje elegido |
| `inventory` | `materials` (id → cantidad), `artifacts` (con uid único), `nextArtifactUid` |
| `gacha` | `characterPity`, `skinPity` (nunca se borran, D65), `skinTarget`, `totalPulls`, `history` (últimas 50) |
| `zones.defeatedMainBoss` | zonas cuyo jefe principal ya cayó |
| `records` | mejor tiempo extra y mejor ronda del endless, por zona |
| `daily` | día, misiones, modo diario hecho, segundos jugados hoy, premios por tiempo cobrados |
| `weekly` | semana, misiones, premio del modo semanal cobrado |
| `boosts` | `{ kind, multiplier, remainingSeconds }` (`BoostRules`) |
| `firstClears` | primeras victorias por zona ya cobradas |
| `purchases` | ids de compras con Robux ya entregadas (últimas 200) |

## 3. Decisiones (D65)

1. **Mejoras de arma: de partida.** No van en el perfil.
2. **Boosts: corren solo mientras el jugador está en el juego.** Si sale, se congelan.
3. **Pity: se guarda para siempre**, nunca se borra entre temporadas.
4. **Personajes iniciales: los tres gratis** (Alucard, Guts y Frieren). Los demás, por misiones, el gacha y eventos.
5. **Prestigio: en duda.** Idea del usuario: árbol de dupes por personaje, hasta 4 dupes, con puntos de dupes como moneda. El perfil ya tiene `dupes` y `dupePoints`; los campos de prestigio se mantienen mientras se decide.

Decisiones de Claude, a confirmar:
- Corte del día y de la semana a las **00:00 UTC**, con la semana empezando el lunes (`ResetClock`).
- Con dos boosts del mismo tipo y distinto multiplicador, vale el más alto y solo ese corre; el otro espera su turno.
- `dupePoints` es global, no por personaje.

## 4. Lo que NO va en el perfil

- **El oro y las mejoras de la partida:** viven en el servidor de la partida.
- **Rankings públicos:** `OrderedDataStore`, una tabla por ranking y zona.
- **Anuncios del gacha:** `MessagingService`.
- **Las definiciones** (personajes, skins, misiones, artefactos): están en `Shared/Data`; el perfil guarda solo ids y números.

## 5. Cómo agregar un campo o cambiar la forma

1. Cambiar la plantilla y subir `ProfileTemplate.Version`.
2. Agregar en `ProfileMigrations.Steps[versión anterior]` el paso que convierte los perfiles viejos (si con completar la plantilla no alcanza).
3. Agregar su corrección en `ProfileValidation.Sanitize` y un test en `tests/Save/Profile.spec.luau`.

## 6. Pruebas

- `tests/Save/Profile.spec.luau`: plantilla, migraciones, completado, corrección, revisión antes de guardar, reinicios.
- `tests/Rules/ResetClock.spec.luau` y `tests/Rules/BoostRules.spec.luau`.
- Falta: una prueba en Play (Studio, en memoria) de cargar, cambiar, salir y volver a entrar.
