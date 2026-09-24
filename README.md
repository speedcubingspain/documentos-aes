# documentos-aes

Documentos de la **Asociación Española de Speedcubing** (reglamentos, políticas, etc.) escritos en Markdown y convertidos automáticamente a PDF respetando la imagen corporativa de la AES.

- Rama **`main`** → se publica en **<https://documentos.speedcubingspain.org>** (público).
- Rama **`develop`** → se genera en `backup.documentos.speedcubingspain.org` (usuario + contraseña).

## Cómo colaborar en los documentos

El flujo de trabajo para crear, editar, revisar y publicar documentos está en:

**➡️ [`docs/guia-de-contribucion.md`](docs/guia-de-contribucion.md)**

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
