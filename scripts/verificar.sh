#!/usr/bin/env bash
# Verifica el código antes de commitear: formato (StyLua), lint (Selene) y tipos de Luau (luau-lsp, respeta --!strict).
# Los tests se corren aparte, en Studio (ver README).
# Uso: bash scripts/verificar.sh
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$HOME/.rokit/bin:$PATH"

TYPES=.luau/globalTypes.d.luau
if [ ! -f "$TYPES" ]; then
	mkdir -p .luau
	echo "Descargando los tipos de Roblox para luau-lsp..."
	curl -sSL -o "$TYPES" https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.d.luau
fi

echo "== StyLua"
stylua --check src tests

echo "== Selene"
selene src tests

echo "== Tipos (luau-lsp)"
rojo sourcemap default.project.json -o sourcemap.json
luau-lsp analyze --sourcemap=sourcemap.json --definitions="$TYPES" \
	--ignore="Packages/**" --ignore="DevPackages/**" --ignore="ServerPackages/**" \
	src tests 2>&1 | grep -v -E '^\[(INFO|WARN)\]' || true
# luau-lsp devuelve error si encuentra problemas; se vuelve a correr para usar su código de salida
luau-lsp analyze --sourcemap=sourcemap.json --definitions="$TYPES" \
	--ignore="Packages/**" --ignore="DevPackages/**" --ignore="ServerPackages/**" \
	src tests >/dev/null 2>&1 || { echo "Hay errores de tipos (arriba)."; exit 1; }

echo "Todo bien."
