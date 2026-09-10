# Cómo añadir documentos

## Añadir un documento

1. Crea un archivo `.md` en el repositorio (fuera de las carpetas `docs/`, `assets/` y `bin/`)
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
  assets/            ← estética (logo, CSS, plantilla de cabecera), NO se convierte
  bin/               ← script de build, NO se convierte
  docs/              ← solo documentación del repo, NO se convierte a PDF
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
- Cualquier `.md` dentro de `docs/`, `assets/`, `bin/` u `OldDocs/`

---

## Eliminar un documento

```bash
git rm "Nombre del documento.md"
git commit -m "docs: eliminar Nombre del documento"
git push origin main
```

> El PDF desaparece del servidor en el siguiente build. Si no hay más cambios en `main`, lanza el pipeline manualmente desde Jenkins.

---

## Estética de los PDF

Los documentos se convierten con **pandoc + WeasyPrint** (sin LaTeX) aplicando la estética de la
AES, inspirada en los documentos educativos de la WCA:

- **Portada automática**: la primera página lleva el logo vertical de la AES y el título del
  documento (el primer encabezado `#`), centrados. No hace falta añadirla a mano; tampoco repitas
  el título dentro del cuerpo, se elimina automáticamente de la primera línea.
- **Cabecera** en cada página: título del documento (izquierda) y logo horizontal de la AES
  (derecha), con una línea horizontal debajo.
- **Pie** en cada página (como los documentos antiguos): "Asociación Española de Speedcubing" +
  contacto y web a la izquierda, número de página a la derecha, con una línea roja encima. El
  contenido del pie está en `assets/footer.html`.
- **Fuente**: Montserrat.
- **Sin tabla de contenidos**.

La estética vive en `assets/`: `style.css`, `header.html`, y los logos
(`AES-LOGO_2020_P_H_col.png` en la cabecera, `AES-LOGO_2020_P_V_col.png` en la portada,
`aes-logo.svg` para el atajo `{logo}` dentro de los documentos). Para cambios de estilo globales,
edita `assets/style.css`.

---

## Formato del documento

Markdown estándar:

```markdown
# Título principal      <!-- se usa como título de la portada -->

## Sección

Texto normal, **negrita**, *cursiva*.

- Elemento de lista
- Otro elemento

| Columna 1 | Columna 2 |
|-----------|-----------|
| Valor     | Valor     |
```

### Listas numeradas

Usa 3 espacios de sangría por nivel y **no dejes líneas en blanco** entre elementos. Se numeran
automáticamente como `1.`, `1.1`, `1.1.1`:

```markdown
1. Primer punto
   1. Subpunto
   2. Subpunto
2. Segundo punto
```

### Recursos de pandoc disponibles

- **Salto de página** antes de un encabezado:

  ```markdown
  ## Sección en página nueva {.page-break-before}
  ```

- **Cajas destacadas** (bloque con `:::`, mínimo 3 dos puntos):

  ```markdown
  ::: {.box .warning}
  Contenido importante que hay que resaltar.
  :::
  ```

  Clases disponibles: `example` (verde), `attention` (amarillo), `warning` (rojo),
  `important` (rojo, antepone «IMPORTANTE:»).

- **Alineación**: `{.text-center}`, `{.text-right}`, `{.text-left}` en un encabezado o bloque.
- **Imágenes**: crea una carpeta `images/` junto al documento y referénciala:
  `![](images/mi-imagen.png)`.
- **Etiqueta de versión**: `### Versión 1.0 {.version}`.

---

## Referencias a artículos

Para enlazar a otro artículo **del mismo documento** (como en las *regulations* de la WCA), escribe
un enlace con destino `aes:N`, donde `N` es el número de artículo. El texto entre corchetes lo
eliges tú:

```markdown
... se seguirá el proceso descrito en el [artículo 2.3.a](aes:2).

... sin perjuicio a lo dispuesto en el [Artículo 1.3](aes:1).
```

En el PDF, el texto sale como enlace azul y, al pulsarlo, salta a ese artículo.

También puedes enlazar a un capítulo con `aes:cap:` seguido del número romano **en mayúscula**:

```markdown
... contemplado en el [Capítulo I](aes:cap:I) de este reglamento.
```

Los encabezados `## Artículo N.- ...` y `# CAPÍTULO X` reciben el ancla automáticamente; no hay que
añadir nada en el destino.

> Si una referencia apunta a un artículo que no existe (o la sintaxis `aes:` está mal escrita), el
> pipeline **falla** y no publica. Así no se cuela una referencia rota.

### A otros documentos

Cada documento tiene un **alias** definido en `assets/documentos.map`. Con ese alias enlazas al
documento entero o a un artículo/capítulo suyo:

```markdown
... siguiendo el [Reglamento de Régimen Interno](aes:rri).

... como recoge el [artículo 5 del RRI](aes:rri:5).

... en el [Capítulo I de la Política de Colaboración y Material](aes:colab:cap:I).
```

| Sintaxis | Enlaza a |
|---|---|
| `aes:<alias>` | el PDF de ese documento |
| `aes:<alias>:<N>` | el Artículo N de ese documento |
| `aes:<alias>:cap:<X>` | el Capítulo X (romano en mayúscula) de ese documento |

Los alias disponibles están en `assets/documentos.map`. Para añadir un documento nuevo, añade
también su alias ahí. Igual que antes, si el alias no existe o el artículo destino no existe, el
build **falla**.

> Nota: el salto a un artículo concreto de *otro* PDF funciona en Chrome y Firefox; algunos visores
> lo ignoran y abren el PDF por el principio.

### A documentos de la WCA

```markdown
... según el [Código de Ética de la WCA](wcadoc{documents/policies/external/WCA_Code_of_Ethics.pdf}).

... ver las [regulaciones](wca{regulations/}).
```

`wca{ruta}` → `https://www.worldcubeassociation.org/ruta` · `wcadoc{ruta}` → `https://documents.worldcubeassociation.org/ruta`

### A otras webs

Un enlace de Markdown normal: `[texto](https://...)`.

---

## Previsualizar en local

Con [Docker](https://www.docker.com/get-started/) instalado, desde la raíz del repo:

```bash
docker build -t aes-docs-builder .
docker run --rm -v "$PWD:/data" -w /data aes-docs-builder bash bin/build.sh
```

Los PDF quedan en `output/`.
