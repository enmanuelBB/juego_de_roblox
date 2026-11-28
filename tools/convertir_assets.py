"""
Convierte los datos del juego de Unity (Assets/Data/**/*.asset, ScriptableObjects) en tablas de Luau
en src/Shared/Data/Generated/, para que Roblox use exactamente los mismos números.

Uso (desde la raíz de este repo):
    python tools/convertir_assets.py                     # busca el proyecto de Unity en ../la primera nunca se olvida
    python tools/convertir_assets.py --unity "RUTA"      # o se le indica dónde está

Necesita PyYAML: python -m pip install --user pyyaml

Qué hace con cada campo:
- Los campos de Unity (m_*) se descartan.
- Una referencia a otro asset de datos ({fileID, guid}) se cambia por el id de ese asset (texto).
- Las referencias a recursos de Unity (prefabs, sonidos, sprites, materiales) se descartan: en Roblox se rehacen.
- Los bool de C# (Unity los guarda como 0/1) pasan a true/false, y los enum pasan a su nombre ("Boss"),
  leyendo los tipos de los campos en los .cs de Assets/Scripts/Core.
- Los campos que el asset no tiene (Unity los completa con el valor inicial del código C#) se completan igual:
  el conversor lee los valores iniciales de los .cs (`public float hoverBob = 0.05f;`). Esos valores también se
  escriben en Generated/Defaults.luau, para crear definiciones nuevas con los mismos valores que en Unity.
"""

from __future__ import annotations

import argparse
import copy
import re
import sys
from pathlib import Path

import yaml

REPO = Path(__file__).resolve().parent.parent
OUT_DIR = REPO / "src" / "Shared" / "Data" / "Generated"

# Carpeta de Assets/Data → archivo de salida.
FOLDERS = {
    "Weapons": "Weapons",
    "Characters": "Characters",
    "Enemies": "Enemies",
    "Waves": "Waves",
    "Abilities": "Abilities",
    "Skills": "SkillTrees",
    "Prestige": "Prestige",
}

NUMBER_TYPES = {"int", "float", "double", "long", "short", "byte", "uint"}


# ---------------------------------------------------------------- tipos y valores iniciales desde C#

# Admite atributos en la misma línea: [Min(1)] public int summonCount = 3;
FIELD_RE = re.compile(
    r'^\s*(?:\[(?:[^\[\]"]|"(?:\\.|[^"\\])*")*\]\s*)*'
    r"public\s+([A-Za-z_][\w<>]*(?:\[\])?)\s+([a-zA-Z_]\w*)\s*(=\s*(.+?))?\s*;"
)
CLASS_RE = re.compile(r"\b(?:class|struct)\s+(\w+)(?:\s*:\s*(\w+))?")
ENUM_RE = re.compile(r"public\s+enum\s+(\w+)\s*\{([^}]*)\}", re.S)
STRING_RE = re.compile(r'"(?:\\.|[^"\\])*"')
NUMBER_RE = re.compile(r"^-?\d+(\.\d+)?([eE]-?\d+)?[fFdD]?$")
NEW_OBJECT_RE = re.compile(r"^new\s+(\w+)\s*(?:\(\s*\))?\s*\{(.*)\}$", re.S)
EMPTY_ARRAY_RE = re.compile(r"^new\s+\w+\s*\[\s*0?\s*\]\s*(\{\s*\})?$")


class NewObject:
    """Un `new T { a = 1, b = 2 }` de C#: los valores iniciales de T con esos campos cambiados."""

    def __init__(self, class_name: str, values: dict):
        self.class_name = class_name
        self.values = values


class CSharpTypes:
    """Tipos y valores iniciales de los campos de cada clase de Core (con herencia y clases anidadas), y los enums."""

    def __init__(self, scripts: Path):
        self.classes: dict[str, dict] = {}  # clase → {"base", "fields": {campo: tipo}, "inits": {campo: valor}}
        self.enums: dict[str, dict[int, str]] = {}
        for cs in sorted(scripts.rglob("*.cs")):
            self._read(cs.read_text(encoding="utf-8-sig"))

    def _read(self, text: str):
        text = re.sub(r"//.*", "", text)  # sin comentarios de línea

        for name, body in ENUM_RE.findall(text):
            values: dict[int, str] = {}
            current = -1
            body = STRING_RE.sub('""', body)  # sin textos (pueden tener comas)
            body = re.sub(r"\[[^\]]*\]", "", body)  # sin atributos [Tooltip(...)]
            for raw in body.split(","):
                item = raw.strip()
                if not item:
                    continue
                if "=" in item:
                    label, value = (part.strip() for part in item.split("=", 1))
                    current = int(value)
                else:
                    label = item
                    current += 1
                values[current] = label
            self.enums[name] = values

        # Recorre línea por línea contando llaves para saber en qué clase está cada campo.
        stack: list[tuple[str, int]] = []
        pending: str | None = None
        depth = 0
        for line in text.splitlines():
            clean = STRING_RE.sub('""', line)
            declared = CLASS_RE.search(clean)
            if declared and "enum" not in clean:
                pending = declared.group(1)
                self.classes.setdefault(pending, {"base": declared.group(2), "fields": {}, "inits": {}})
            field = FIELD_RE.match(line)
            is_expression = field is not None and (field.group(4) or "").startswith(">")  # `public bool X => ...;`
            if field and stack and not is_expression:
                owner = self.classes[stack[-1][0]]
                type_name, name, initializer = field.group(1), field.group(2), field.group(4)
                owner["fields"].setdefault(name, type_name)
                if initializer is not None:
                    owner["inits"].setdefault(name, initializer.strip())
            for ch in clean:
                if ch == "{":
                    depth += 1
                    if pending:
                        stack.append((pending, depth))
                        pending = None
                elif ch == "}":
                    if stack and stack[-1][1] == depth:
                        stack.pop()
                    depth -= 1

    def field_type(self, owner: str | None, field: str) -> str:
        seen = set()
        while owner and owner in self.classes and owner not in seen:
            seen.add(owner)
            fields = self.classes[owner]["fields"]
            if field in fields:
                return fields[field]
            owner = self.classes[owner]["base"]
        return ""

    # -- valores iniciales

    def parse_literal(self, type_name: str, text: str):
        """Convierte el valor inicial de C# en un valor de Python. None si no se sabe (se deja sin valor)."""
        text = text.strip()
        element = type_name[:-2] if type_name.endswith("[]") else type_name
        if NUMBER_RE.match(text):
            number = float(text.rstrip("fFdD"))
            return int(number) if number.is_integer() and type_name in ("int", "long", "short", "byte", "uint") else number
        if text in ("true", "false"):
            return text == "true"
        if text.startswith('"') and text.endswith('"'):
            return bytes(text[1:-1], "utf-8").decode("unicode_escape").encode("latin-1").decode("utf-8")
        if element in self.enums and text.startswith(element + "."):
            return text.split(".", 1)[1]
        if EMPTY_ARRAY_RE.match(text):
            return []
        created = NEW_OBJECT_RE.match(text)
        if created and created.group(1) in self.classes:
            class_name = created.group(1)
            values = {}
            for part in created.group(2).split(","):
                if "=" not in part:
                    continue
                key, raw = (piece.strip() for piece in part.split("=", 1))
                parsed = self.parse_literal(self.field_type(class_name, key), raw)
                if parsed is not None:
                    values[key] = parsed
            return NewObject(class_name, values)
        return None

    def implicit_default(self, type_name: str):
        """El valor que C# da a un campo sin valor inicial."""
        if type_name in NUMBER_TYPES:
            return 0
        if type_name == "bool":
            return False
        if type_name in self.enums:
            return self.enums[type_name].get(0)
        return None

    def defaults_for(self, class_name: str) -> dict:
        """Valores iniciales de todos los campos de la clase (con los de sus bases)."""
        chain = []
        current, seen = class_name, set()
        while current and current in self.classes and current not in seen:
            seen.add(current)
            chain.append(current)
            current = self.classes[current]["base"]

        result: dict = {}
        for name in reversed(chain):  # la base primero
            info = self.classes[name]
            for field, type_name in info["fields"].items():
                if field in info["inits"]:
                    value = self.parse_literal(type_name, info["inits"][field])
                else:
                    value = self.implicit_default(type_name)
                if value is not None:
                    result[field] = self.resolve(value)
        return result

    def resolve(self, value):
        if isinstance(value, NewObject):
            merged = self.defaults_for(value.class_name)
            merged.update({key: self.resolve(inner) for key, inner in value.values.items()})
            return merged
        return value


# ---------------------------------------------------------------- lectura de assets

TAG_RE = re.compile(r"^--- !u!\d+ &\d+.*$", re.M)


def load_asset(path: Path) -> dict:
    text = path.read_text(encoding="utf-8")
    text = text.replace("%TAG !u! tag:unity3d.com,2011:", "")
    text = TAG_RE.sub("---", text)
    docs = [d for d in yaml.safe_load_all(text) if d]
    return docs[0]["MonoBehaviour"]


def guid_of(asset: Path) -> str:
    meta = asset.with_suffix(asset.suffix + ".meta").read_text(encoding="utf-8")
    return re.search(r"^guid:\s*(\w+)", meta, re.M).group(1)


# ---------------------------------------------------------------- conversión

class Converter:
    def __init__(self, types: CSharpTypes, ids_by_guid: dict[str, str]):
        self.types = types
        self.ids_by_guid = ids_by_guid
        self.dropped: set[str] = set()

    def value(self, owner: str | None, field: str, value):
        """Convierte `value`, el campo `field` de la clase `owner`."""
        if isinstance(value, dict) and "fileID" in value:
            guid = value.get("guid")
            if guid in self.ids_by_guid:
                return self.ids_by_guid[guid]
            if value.get("fileID", 0) != 0:
                self.dropped.add(field)
            return None  # recurso de Unity o referencia vacía

        type_name = self.types.field_type(owner, field)
        element_type = type_name[:-2] if type_name.endswith("[]") else type_name

        if isinstance(value, list):
            items = [self.value(owner, field, item) for item in value]
            return [item for item in items if item is not None]
        if isinstance(value, dict):
            nested = element_type if element_type in self.types.classes else None
            return self.object(nested, value)
        if type_name == "bool" and value in (0, 1):
            return value == 1
        if element_type in self.types.enums and isinstance(value, int):
            return self.types.enums[element_type].get(value, value)
        return value

    def object(self, class_name: str | None, data: dict) -> dict:
        """Un objeto del asset, completado con los valores iniciales de C# de los campos que no trae."""
        result = copy.deepcopy(self.types.defaults_for(class_name)) if class_name else {}
        for key, inner in data.items():
            if not key.startswith("m_"):
                result[key] = self.value(class_name, key, inner)
        return result


def lua_string(text: str) -> str:
    escaped = text.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n").replace("\r", "")
    return f'"{escaped}"'


IDENT_RE = re.compile(r"^[A-Za-z_]\w*$")


def to_lua(value, indent: int = 0) -> str:
    pad = "\t" * indent
    if value is None:
        return "nil"
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, (int, float)):
        return repr(value)
    if isinstance(value, str):
        return lua_string(value)
    if isinstance(value, list):
        if not value:
            return "{}"
        inner = "".join(f"{pad}\t{to_lua(item, indent + 1)},\n" for item in value)
        return "{\n" + inner + pad + "}"
    if isinstance(value, dict):
        items = [(k, v) for k, v in value.items() if v is not None]
        if not items:
            return "{}"
        lines = []
        for key, item in items:
            key_text = key if IDENT_RE.match(key) else f"[{lua_string(key)}]"
            lines.append(f"{pad}\t{key_text} = {to_lua(item, indent + 1)},\n")
        return "{\n" + "".join(lines) + pad + "}"
    raise TypeError(f"no sé convertir {type(value)}")


HEADER = (
    "--!nocheck\n"
    "-- (Sin revisión de tipos: son datos. Los tipos se revisan en los módulos que los usan, ver GameData.)\n"
    "-- GENERADO por tools/convertir_assets.py desde {source} del proyecto de Unity.\n"
    "-- No editar a mano: cambiar {what} en Unity (o el conversor) y volver a generar.\n\n"
)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--unity", type=Path, default=REPO.parent / "la primera nunca se olvida")
    args = parser.parse_args()

    data_dir = args.unity / "Assets" / "Data"
    scripts_dir = args.unity / "Assets" / "Scripts" / "Core"
    if not data_dir.is_dir():
        print(f"No encuentro {data_dir}. Indica la carpeta del proyecto de Unity con --unity.", file=sys.stderr)
        return 1

    types = CSharpTypes(scripts_dir)

    assets = sorted(data_dir.rglob("*.asset"))
    raw = {path: load_asset(path) for path in assets}
    ids_by_guid = {guid_of(path): (data.get("id") or data["m_Name"]) for path, data in raw.items()}
    converter = Converter(types, ids_by_guid)

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    used_classes: set[str] = set()
    for folder, out_name in FOLDERS.items():
        entries = {}
        for path, data in raw.items():
            if path.parent.name != folder:
                continue
            asset_id = data.get("id") or data["m_Name"]
            class_name = data.get("m_EditorClassIdentifier", "").split("::")[-1]
            used_classes.add(class_name)
            fields = {"_class": class_name, "_asset": path.name}
            fields.update(converter.object(class_name, data))
            fields["id"] = asset_id
            entries[asset_id] = fields

        source = HEADER.format(source=f"Assets/Data/{folder}/", what="el asset") + f"return {to_lua(entries)}\n"
        (OUT_DIR / f"{out_name}.luau").write_text(source, encoding="utf-8", newline="\n")
        print(f"{out_name}.luau: {len(entries)} assets")

    # Valores iniciales de las clases de datos y de las clases que usan dentro (UpgradeStat, BossAbility...).
    pending, defaults = sorted(used_classes), {}
    while pending:
        name = pending.pop()
        if name in defaults or name not in types.classes:
            continue
        defaults[name] = types.defaults_for(name)
        for type_name in types.classes[name]["fields"].values():
            element = type_name[:-2] if type_name.endswith("[]") else type_name
            if element in types.classes and element not in defaults:
                pending.append(element)
    source = HEADER.format(source="los .cs de Assets/Scripts/Core", what="el valor inicial del campo")
    source += "-- Valores iniciales de cada clase de datos, como los pone Unity al crear una nueva.\n"
    source += f"return {to_lua(dict(sorted(defaults.items())))}\n"
    (OUT_DIR / "Defaults.luau").write_text(source, encoding="utf-8", newline="\n")
    print(f"Defaults.luau: {len(defaults)} clases")

    if converter.dropped:
        print("Referencias a recursos de Unity descartadas (se rehacen en Roblox): " + ", ".join(sorted(converter.dropped)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
