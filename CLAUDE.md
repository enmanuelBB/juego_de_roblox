# Instrucciones para Claude

- Proyecto de Roblox en Luau, sincronizado con Rojo. Reescritura del juego de Unity que está en `../la primera nunca se olvida`.
- **El plan manda:** `../la primera nunca se olvida/docs/PLAN_MIGRACION_ROBLOX.md` (fases, equivalencias Unity → Roblox, inventario por archivo). Al portar un sistema, leer el `.cs` original y sus tests en `Assets/Tests/EditMode` y conservar números y reglas.
- El código se edita **solo en archivos** (`src/`, `tests/`). Nunca con `multi_edit` del MCP de Studio sobre scripts que sincroniza Rojo: Rojo los pisa.
- El MCP de Roblox Studio (`Roblox_Studio`) se usa para: el mapa, ejecutar Luau, playtest, consola y capturas. Verificar los cambios en Studio (Play + consola/captura), no solo con tests.
- `Shared/` no requiere nada de `Server/` ni de `Client/`. `--!strict` en los módulos de `Shared/`.
- Antes de dar algo por terminado: `stylua src tests`, `selene src tests` y correr los tests con `execute_luau` en modo Edit: `return require(game.ServerStorage.Tests.RunTests:Clone())()` (el `:Clone()` esquiva la caché de `require`; devuelve `{success, passed, failed, total}` y el detalle sale en `get_console_output`).
- Herramientas en `~/.rokit/bin` (si no están en el PATH de la shell: `export PATH="$HOME/.rokit/bin:$PATH"`).
