# The Last Gate (juego_de_roblox)

Juego de Roblox (Luau): versión del juego de Unity `la primera nunca se olvida`. Es una reescritura del proyecto de Unity que conserva el diseño, los números y las reglas. El plan completo está en el repo de Unity: `docs/PLAN_MIGRACION_ROBLOX.md`.

## Herramientas

Se instalan con [Rokit](https://github.com/rojo-rbx/rokit), que fija las versiones en `rokit.toml`:

| Herramienta | Para qué |
|---|---|
| **Rojo** | Sincroniza los archivos `.luau` de `src/` con Roblox Studio |
| **Wally** | Paquetes (Fusion, Signal, ProfileStore, Jest) |
| **StyLua** | Formato del código |
| **Selene** | Linter |

En un PC nuevo:

```sh
rokit install      # instala las versiones de rokit.toml
wally install      # descarga Packages/, ServerPackages/ y DevPackages/
```

Extensiones de VS Code recomendadas: Rojo, Luau LSP, StyLua y Selene (VS Code las sugiere al abrir la carpeta).

## Trabajar

1. `rojo serve`
2. En Studio: pestaña **Plugins** > **Rojo** > **Connect**.
3. Editar en VS Code. Rojo copia los cambios a Studio al guardar.

**Regla:** los scripts se editan **solo en los archivos**. Si se editan dentro de Studio, Rojo los pisa. Studio se usa para el mapa, los modelos y probar.

## Estructura

```
src/
  Shared/   -> ReplicatedStorage.Shared       lógica pura y datos (= Game.Core en Unity)
    Data/      datos y sus fórmulas: GameData (acceso), *Definition (fórmulas de cada tipo)
      Generated/   GENERADO desde los .asset de Unity con tools/convertir_assets.py (no editar a mano)
    Rules/     reglas puras: CombatMath, FuryMeter, SkillTreeRules...
    Net/       definición de RemoteEvents/RemoteFunctions (un solo lugar)
    Util/      Mathf: imita a Unity donde Luau da otros números (redondeo, normalizar, ángulos)
  Server/   -> ServerScriptService.Server     autoridad: oleadas, enemigos, daño, dinero, XP, guardado
  Client/   -> StarterPlayerScripts.Client    input, cámara, armas en mano, VFX, UI
tests/      -> ServerStorage.Tests            tests de Shared/ con Jest-Lua (*.spec.luau)
```

`Shared/` no puede requerir nada de `Server/` ni de `Client/`.

## Datos del juego (desde Unity)

Los números (armas, personajes, enemigos, oleadas, habilidades, árboles, prestigio) salen de los `.asset` del proyecto de Unity. Para regenerarlos después de cambiar algo en Unity:

```sh
python -m pip install --user pyyaml   # una sola vez
python tools/convertir_assets.py      # busca el proyecto de Unity en ../la primera nunca se olvida
```

Los campos que un asset no trae se completan con el valor inicial del código C#, igual que hace Unity. Con Rojo conectado, si `rojo serve` se cae al regenerar (un error conocido de Rojo en Windows), volver a correrlo y reconectar el plugin.

## Tests

Jest-Lua necesita el flag `FFlagEnableLoadModule` en Studio. Se activa una vez (y de nuevo después de cada actualización de Studio):

```sh
powershell -ExecutionPolicy Bypass -File scripts/habilitar-tests.ps1
```

Después de reiniciar Studio y con Rojo conectado, en la barra de comandos de Studio (el `:Clone()` evita que `require` use una versión vieja guardada en caché):

```lua
require(game.ServerStorage.Tests.RunTests:Clone())()
```

## Comprobaciones antes de commitear

```sh
bash scripts/verificar.sh
```

Corre StyLua (formato), Selene (lint) y luau-lsp (tipos: respeta `--!strict`). Los tests se corren aparte, en Studio.
