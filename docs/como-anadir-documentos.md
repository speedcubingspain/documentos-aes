# Cómo añadir documentos

## Añadir un documento

1. Crea un archivo `.md` en el repositorio (fuera de la carpeta `docs/`)
2. Haz commit y push a `develop` → se genera el PDF en backup
3. Cuando esté listo, haz merge a `main` → se publica en `documentos.speedcubingspain.org`

### Ejemplo

```bash
# Crear el documento
echo "# Mi documento\n\nContenido..." > "Nombre del documento.md"

git add "Nombre del documento.md"
git commit -m "docs: añadir Nombre del documento"
git push origin develop   # preview en backup
git push origin main      # publicar
```

---

## Estructura de carpetas

Puedes organizar los documentos en subcarpetas. La estructura se respeta en los PDFs generados.

```
documentos-aes/
  Estatutos.md
  Reglamento interno.md
  Actas/
    Acta 2025-01.md
    Acta 2025-02.md
  docs/              ← solo documentación del repo, NO se convierte a PDF
    pipeline.md
    como-anadir-documentos.md
```

Resultado en `documentos.speedcubingspain.org`:
```
Estatutos.pdf
Reglamento interno.pdf
Actas/
  Acta 2025-01.pdf
  Acta 2025-02.pdf
```

---

## Archivos que NO se convierten

- `README.md`
- Cualquier `.md` dentro de la carpeta `docs/`

---

## Eliminar un documento

```bash
git rm "Nombre del documento.md"
git commit -m "docs: eliminar Nombre del documento"
git push origin main
```

> El PDF desaparece del servidor en el siguiente build. Si no hay más cambios en `main`, lanza el pipeline manualmente desde Jenkins.

---

## Formato del documento

Los documentos se convierten con `pandoc` + `xelatex`. Puedes usar Markdown estándar:

```markdown
# Título principal

## Sección

Texto normal, **negrita**, *cursiva*.

- Elemento de lista
- Otro elemento

| Columna 1 | Columna 2 |
|-----------|-----------|
| Valor     | Valor     |
```

Para estilos avanzados (portadas, numeración de páginas, etc.) consulta la documentación de pandoc.
