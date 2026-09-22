# documentos-aes

Documentos internos de la **Asociación Española de Speedcubing** (reglamentos, políticas, etc.) escritos en Markdown y convertidos automáticamente a PDF con la estética de la AES.

- Rama **`main`** → se publica en **<https://documentos.speedcubingspain.org>** (público).
- Rama **`develop`** → se genera en `backup.documentos.speedcubingspain.org` (usuario + contraseña).

## Cómo editar o añadir un documento

Todo (crear, editar, borrar, dar formato, poner referencias entre documentos, previsualizar) está en:

**➡️ [`docs/como-anadir-documentos.md`](docs/como-anadir-documentos.md)**

Resumen del flujo:

1. Edita el `.md` en una **rama** (o directamente en GitHub con el lápiz ✏️).
2. Abre un **Pull Request** hacia `main`.
3. GitHub valida que el documento compila (marca verde/roja en el PR) y deja los PDF de prueba descargables.
4. Tras aprobar los cambios en reunión, un miembro de la Junta Directiva **aprueba** el Pull Request.
5. Para que el cambio al documento entre en vigor, se deberá hacer **Squash and merge**.
6. Al fusionar en `main`, se publica solo.

## Cómo funciona por dentro

Toolchain, infraestructura, Jenkins, el VPS: [`docs/pipeline.md`](docs/pipeline.md).

## Estructura del repositorio

```
*.md                 los documentos (se convierten a PDF)
assets/              estética: CSS, fuentes, logos, plantillas de cabecera/pie, alias de documentos
bin/build.sh         script que hace la conversión
bin/refs.py          resuelve y valida las referencias entre documentos
Dockerfile           imagen con pandoc + WeasyPrint
docs/                esta documentación (NO se convierte a PDF)
```
