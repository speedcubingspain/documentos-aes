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
# Base pública donde se sirven los PDF (para las referencias a otros documentos).
PUBLIC_BASE_URL="${PUBLIC_BASE_URL:-https://documentos.speedcubingspain.org}"

# Emblema (solo el cubo) para el atajo {logo} usado dentro de los documentos.
logo="$(realpath ./assets/aes-logo.svg)"
# Lockup horizontal para la cabecera de cada página.
header_logo="$(realpath ./assets/AES-LOGO_2020_P_H_col.png)"
# Lockup vertical para la portada.
cover_logo="$(realpath ./assets/AES-LOGO_2020_P_V_col.png)"
stylesheet="$(realpath ./assets/style.css)"
header_template="$(realpath ./assets/header.html)"
footer_template="$(realpath ./assets/footer.html)"

rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR" "$OUTPUT_DIR"

# Archivos .md que NO se convierten: README y todo lo que hay en .github/, docs/,
# assets/, bin/, OldDocs/ y la carpeta de build.
mapfile -t md_files < <(
  find . -type f -name '*.md' \
    ! -path './.git/*' \
    ! -path './.github/*' \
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

    # Normalizar a NFC: algunos documentos traen acentos descompuestos (i + ´)
    # tras la conversión de docx, y eso rompe las búsquedas por texto ("Artículo").
    python3 -c "import unicodedata,sys; sys.stdout.write(unicodedata.normalize('NFC', open(sys.argv[1], encoding='utf-8').read()))" "$work" > "$work.nfc"
    mv "$work.nfc" "$work"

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

    # --- Referencias (mismo documento y a otros documentos) ------------------
    # Anclas estables en los encabezados de artículo y capítulo:
    #    ## Artículo 5.- Miembros   ->   ## Artículo 5.- Miembros {#articulo-5}
    #    # CAPÍTULO II              ->   # CAPÍTULO II {#capitulo-ii}
    sed -i -E '/\{#/! s/^(##[[:space:]]+Artículo[[:space:]]+([0-9]+)\..*)$/\1 {#articulo-\2}/' "$work"
    sed -i -E '/\{#/! s/^(#[[:space:]]+CAPÍTULO[[:space:]]+([IVXLCDM]+)([[:space:]].*)?)$/\1 {#capitulo-\L\2}/' "$work"

    # Atajos de la WCA (igual que thewca/wca-documents)
    sed -i -E 's#wca\{([^}]*)\}#https://www.worldcubeassociation.org/\1#g' "$work"
    sed -i -E 's#wcadoc\{([^}]*)\}#https://documents.worldcubeassociation.org/\1#g' "$work"

    # Resolver y validar todas las referencias aes: (falla el build si algo no cuadra)
    python3 bin/refs.py "$work" --index-dir . --map assets/documentos.map --base-url "$PUBLIC_BASE_URL"
    # ------------------------------------------------------------------------

    # Eliminar del cuerpo la primera línea de título (ya va en la portada)
    sed -i '0,/^#[[:space:]]/{/^#[[:space:]]/d;}' "$work"

    # Construir la cabecera y el pie corrientes + la portada y anteponerlos al documento
    header_html="$(
      sed -e "s#{document_title}#${document_title//&/\\&}#g" \
          -e "s#{logo}#$header_logo#g" "$header_template"
    )"
    footer_html="$(cat "$footer_template")"

    # La cabecera y el pie corrientes van DENTRO de la portada: así WeasyPrint
    # los "ve" desde la página 1 (el pie aparece también en la portada; la
    # cabecera se oculta en la portada vía @page cover).
    cover_html='<div class="cover">'"$header_html$footer_html"'<div class="cover-inner"><img class="cover-logo" src="'"$cover_logo"'" alt="Logo de la AES" /><h1 class="cover-title">'"$document_title"'</h1></div></div>'
    {
      printf '%s\n\n' "$cover_html"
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
