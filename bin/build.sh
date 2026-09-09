#!/bin/bash
# ---------------------------------------------------------------------------
# Convierte los documentos .md del repositorio en PDF con la estética de la AES
# (portada + cabecera + pie), usando pandoc + WeasyPrint.
#
# Adaptado de thewca/wca-documents (bin/build.sh).
#
# Uso:   bash bin/build.sh
# Salida: $OUTPUT_DIR (por defecto ./output), respetando la estructura de carpetas.
# ---------------------------------------------------------------------------
set -euo pipefail

OUTPUT_DIR="${OUTPUT_DIR:-output}"
BUILD_DIR="build"

# Emblema (solo el cubo) para el atajo {logo} usado dentro de los documentos.
logo="$(realpath ./assets/aes-logo.svg)"
# Lockup horizontal para la cabecera de cada página.
header_logo="$(realpath ./assets/AES-LOGO_2020_P_H_col.png)"
# Lockup vertical para la portada.
cover_logo="$(realpath ./assets/AES-LOGO_2020_P_V_col.png)"
stylesheet="$(realpath ./assets/style.css)"
header_template="$(realpath ./assets/header.html)"

rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR" "$OUTPUT_DIR"

# Archivos .md que NO se convierten: README y todo lo que hay en docs/, assets/,
# bin/, OldDocs/ y la carpeta de build.
mapfile -t md_files < <(
  find . -type f -name '*.md' \
    ! -path './.git/*' \
    ! -path './docs/*' \
    ! -path './assets/*' \
    ! -path './bin/*' \
    ! -path './OldDocs/*' \
    ! -path "./$BUILD_DIR/*" \
    ! -path "./$OUTPUT_DIR/*" \
    ! -name 'README.md' \
    | sort
)

if [ "${#md_files[@]}" -eq 0 ]; then
  echo "No hay archivos .md que convertir."
else
  for file in "${md_files[@]}"; do
    rel="${file#./}"
    work="$BUILD_DIR/$rel"
    html="${work%.md}.html"
    out="$OUTPUT_DIR/${rel%.md}.pdf"

    mkdir -p "$(dirname "$work")" "$(dirname "$out")"
    cp "$file" "$work"

    # Quitar el BOM inicial si existe
    sed -i '1s/^\xEF\xBB\xBF//' "$work"

    # Título del documento = primer encabezado de nivel 1
    document_title="$(
      grep -m1 -E '^#[[:space:]]+' "$work" \
        | sed -E 's/^#[[:space:]]+//; s/[[:space:]]*\{[^}]*\}[[:space:]]*$//; s/[[:space:]]+$//'
    )"
    if [ -z "$document_title" ]; then
      document_title="$(basename "${rel%.md}")"
    fi
    echo "Convirtiendo: $rel  ->  $out"

    # Sustituir {logo} por la ruta absoluta del SVG (por si se usa en el cuerpo)
    sed -i "s#{logo}#$logo#g" "$work"

    # Eliminar del cuerpo la primera línea de título (ya va en la portada)
    sed -i '0,/^#[[:space:]]/{/^#[[:space:]]/d;}' "$work"

    # Construir la cabecera corriente + la portada y anteponerlas al documento
    header_html="$(
      sed -e "s#{document_title}#${document_title//&/\\&}#g" \
          -e "s#{logo}#$header_logo#g" "$header_template"
    )"

    cover_html='<div class="cover"><div class="cover-inner"><img class="cover-logo" src="'"$cover_logo"'" alt="Logo de la AES" /><h1 class="cover-title">'"$document_title"'</h1></div></div>'
    {
      printf '%s\n\n' "$cover_html"
      printf '%s\n\n' "$header_html"
      cat "$work"
    } > "$work.tmp"
    mv "$work.tmp" "$work"

    # Markdown -> HTML (y limpiar estilos que WeasyPrint no entiende)
    pandoc -s --from markdown --to html5 \
      --css "$stylesheet" \
      --metadata pagetitle="$document_title" \
      "$work" \
      | sed -E 's#gap: min\(4vw, 1\.5em\);##; s#overflow-x: auto;##' \
      > "$html"

    # HTML -> PDF
    weasyprint --presentational-hints --encoding utf-8 "$html" "$out"
  done
fi

# Copiar tal cual los PDF que ya estuvieran versionados en el repo
while IFS= read -r pdf; do
  rel="${pdf#./}"
  mkdir -p "$(dirname "$OUTPUT_DIR/$rel")"
  cp "$pdf" "$OUTPUT_DIR/$rel"
  echo "Copiado: $rel"
done < <(
  find . -type f -name '*.pdf' \
    ! -path './.git/*' \
    ! -path "./$BUILD_DIR/*" \
    ! -path "./$OUTPUT_DIR/*"
)

rm -rf "$BUILD_DIR"
echo "Listo. PDFs en: $OUTPUT_DIR/"
