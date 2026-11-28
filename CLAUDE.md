# Instrucciones para Claude

- Proyecto de Roblox en Luau, sincronizado con Rojo. Reescritura del juego de Unity que está en `../la primera nunca se olvida`.
- **El plan manda:** `../la primera nunca se olvida/docs/PLAN_MIGRACION_ROBLOX.md` (fases, equivalencias Unity → Roblox, inventario por archivo). Al portar un sistema, leer el `.cs` original y sus tests en `Assets/Tests/EditMode` y conservar números y reglas.
- El código se edita **solo en archivos** (`src/`, `tests/`). Nunca con `multi_edit` del MCP de Studio sobre scripts que sincroniza Rojo: Rojo los pisa.
- El MCP de Roblox Studio (`Roblox_Studio`) se usa para: el mapa, ejecutar Luau, playtest, consola y capturas. Verificar los cambios en Studio (Play + consola/captura), no solo con tests.
- `Shared/` no requiere nada de `Server/` ni de `Client/`. `--!strict` en los módulos de `Shared/`.
- Antes de dar algo por terminado: `bash scripts/verificar.sh` (StyLua + Selene + tipos con luau-lsp) y correr los tests con `execute_luau` en modo Edit: `return require(game.ServerStorage.Tests.RunTests:Clone())()` (el `:Clone()` esquiva la caché de `require`). Devuelve `{success, passed, failed, total, failedSuites}`: mirar también `failedSuites` (un `.spec` que no carga no suma en `failed`). El detalle sale en `get_console_output`.
- **Convenciones al traducir de C#:**
  - Reglas puras en `src/Shared/Rules/<Nombre>.luau`, con el mismo nombre que el `.cs`, y la cabecera `-- Traducido de Assets/Scripts/...cs (Unity).`
  - Clases: tabla con `__index`, `Nombre.new()`, `export type Nombre = typeof(setmetatable(...))`, y métodos con el **mismo nombre en PascalCase** que en C# (`charges:TryUse(now)`). Las propiedades de C# pasan a métodos (`charges:Max()`). Campos privados con `_` (`self._readyAt`).
  - Clases estáticas de C# (`SlowRules`) son módulos con funciones (`SlowRules.EndTime(...)`).
  - Tests en `tests/<misma carpeta>/<Nombre>.spec.luau`, con el nombre del test de C# traducido al español en el `it(...)`, los mismos números y los mismos comentarios. `Assert.AreEqual(a, b, tol)` → `expect(b).toBeCloseTo(a, dígitos)`.
  - Primero el test (verlo fallar en Studio), después el módulo.
- Herramientas en `~/.rokit/bin` (si no están en el PATH de la shell: `export PATH="$HOME/.rokit/bin:$PATH"`).
