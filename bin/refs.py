#!/usr/bin/env python3
"""
Resuelve las referencias `[texto](aes:...)` de un documento y valida que apunten
a algo que existe. Lo usa bin/build.sh sobre cada copia en build/.

Gramática de `aes:`:

    aes:5              -> #articulo-5                         (mismo documento)
    aes:cap:II         -> #capitulo-ii                        (mismo documento)
    aes:<alias>        -> <base-url>/<archivo>.pdf            (otro documento entero)
                          o la URL directa si el alias es una URL
    aes:<alias>:5      -> <base-url>/<archivo>.pdf#nameddest=articulo-5
    aes:<alias>:cap:II -> <base-url>/<archivo>.pdf#nameddest=capitulo-ii

Los alias se definen en assets/documentos.map (alias = ruta del .md sin extensión, relativa a
la raíz del repo -p.ej. "Actas/Acta 2025-01"-, o una URL).

Si algo no cuadra (sintaxis inválida, alias desconocido, artículo inexistente en el
destino, ...) escribe el error en stderr y termina con código != 0: el build falla.
"""
import argparse
import re
import sys
import unicodedata
import urllib.parse
from pathlib import Path

EXCLUDE_DIRS = {"docs", "assets", "bin", "OldDocs", "build", "output", ".git", ".github"}

ART_RE = re.compile(r"^##\s+Artículo\s+([0-9]+)\.", re.MULTILINE)
CAP_RE = re.compile(r"^#\s+CAPÍTULO\s+([IVXLCDM]+)\b", re.MULTILINE)
LINK_RE = re.compile(r"\]\(aes:([^)]*)\)")

ROMAN = r"[IVXLCDM]+"


def nfc(text: str) -> str:
    return unicodedata.normalize("NFC", text)


def scan_doc(text: str):
    """Devuelve (set de números de artículo, set de capítulos en minúscula)."""
    text = nfc(text)
    arts = {int(m) for m in ART_RE.findall(text)}
    caps = {m.lower() for m in CAP_RE.findall(text)}
    return arts, caps


def build_index(index_dir: Path):
    """Indexa por ruta relativa sin extensión (p.ej. "Actas/Acta 2025-01"), no solo por
    nombre de archivo: así no colisionan documentos con el mismo nombre en carpetas
    distintas, y la ruta sirve tal cual para construir la URL publicada."""
    index = {}
    for md in sorted(index_dir.rglob("*.md")):
        rel = md.relative_to(index_dir)
        if rel.parts[0] in EXCLUDE_DIRS or rel.name == "README.md":
            continue
        arts, caps = scan_doc(md.read_text(encoding="utf-8"))
        key = rel.with_suffix("").as_posix()
        index[key] = {"arts": arts, "caps": caps}
    return index


def load_map(map_path: Path):
    aliases = {}
    if not map_path.exists():
        return aliases
    for raw in map_path.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, _, value = line.partition("=")
        # admite "\" por si alguien edita el mapa de alias en Windows
        aliases[key.strip().lower()] = value.strip().replace("\\", "/")
    return aliases


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("file", type=Path)
    ap.add_argument("--index-dir", type=Path, default=Path("."))
    ap.add_argument("--map", type=Path, required=True)
    ap.add_argument("--base-url", required=True)
    args = ap.parse_args()

    base_url = args.base_url.rstrip("/")
    index = build_index(args.index_dir)
    aliases = load_map(args.map)

    text = args.file.read_text(encoding="utf-8")
    self_arts, self_caps = scan_doc(text)

    errors = []

    def doc_url(rel_path: str) -> str:
        # Codifica cada segmento de carpeta por separado para conservar las "/".
        encoded = "/".join(urllib.parse.quote(part, safe="") for part in rel_path.split("/"))
        return f"{base_url}/{encoded}.pdf"

    def resolve(arg: str):
        # Mismo documento: artículo
        if re.fullmatch(r"[0-9]+", arg):
            n = int(arg)
            if n not in self_arts:
                errors.append(f"aes:{arg} — el Artículo {n} no existe en este documento")
            return f"#articulo-{n}"

        # Mismo documento: capítulo
        m = re.fullmatch(rf"cap:({ROMAN})", arg)
        if m:
            roman = m.group(1).lower()
            if roman not in self_caps:
                errors.append(f"aes:{arg} — el Capítulo {m.group(1)} no existe en este documento")
            return f"#capitulo-{roman}"

        # Otro documento: alias[:artículo | :cap:X]
        m = re.fullmatch(rf"([a-z0-9-]+)(?::([0-9]+)|:cap:({ROMAN}))?", arg, re.IGNORECASE)
        if not m:
            errors.append(f"aes:{arg} — sintaxis inválida")
            return None
        alias, art, cap = m.group(1).lower(), m.group(2), m.group(3)

        if alias not in aliases:
            errors.append(f"aes:{arg} — alias '{alias}' no está en documentos.map")
            return None
        target = aliases[alias]
        is_url = re.match(r"https?://", target)

        if art or cap:
            if is_url:
                errors.append(
                    f"aes:{arg} — '{alias}' es una URL externa; no se puede enlazar a un "
                    f"artículo/capítulo concreto"
                )
                return None
            if target not in index:
                errors.append(f"aes:{arg} — no encuentro el documento '{target}.md'")
                return None
            if art:
                if int(art) not in index[target]["arts"]:
                    errors.append(
                        f"aes:{arg} — el Artículo {art} no existe en '{target}'"
                    )
                return f"{doc_url(target)}#nameddest=articulo-{int(art)}"
            roman = cap.lower()
            if roman not in index[target]["caps"]:
                errors.append(f"aes:{arg} — el Capítulo {cap} no existe en '{target}'")
            return f"{doc_url(target)}#nameddest=capitulo-{roman}"

        # alias a documento entero
        if is_url:
            return target
        if target not in index:
            errors.append(f"aes:{arg} — no encuentro el documento '{target}.md'")
            return None
        return doc_url(target)

    def sub(match):
        resolved = resolve(match.group(1))
        return f"]({resolved})" if resolved is not None else match.group(0)

    new_text = LINK_RE.sub(sub, text)

    if errors:
        print(f"ERROR: {args.file} — referencias mal resueltas:", file=sys.stderr)
        for e in errors:
            print(f"  {e}", file=sys.stderr)
        return 1

    if new_text != text:
        args.file.write_text(new_text, encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main())
