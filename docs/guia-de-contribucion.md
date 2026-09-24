# Guía de contribución a los documentos

## El proceso de cambios

Los documentos publicados en `documentos.speedcubingspain.org` corresponden a la rama **`main`**.
Los cambios se hacen siempre en una rama de trabajo y llegan a `main` mediante un Pull Request.
La validación automática del PR no sustituye la revisión ni la aprobación de la Junta Directiva.

1. La persona o personas asignadas crean una **rama nueva** a partir del estado actualizado de `main`.
2. Trabajan en esa rama y suben los cambios al repositorio.
3. Cuando los cambios quieren pasar a revisión, abren un **Pull Request** hacia `main`.
4. GitHub compila los documentos automáticamente:
   - ✅ verde → todo bien; en la pestaña **Checks → Validar documentos → Summary** puedes
     descargar los PDF de prueba (`documentos-pdf`).
   - ❌ roja → algo falla (una referencia rota, Markdown mal formado, etc.). Abre el check para ver
     el error y corrígelo en la misma rama.
5. Los miembros de la Junta Directiva proponen cambios en la discusión del PR en GitHub o por el
   canal de Slack. La persona asignada incorpora los cambios acordados en la rama del PR.
6. La aprobación del cambio se hace en reunión de Junta Directiva. Después, un miembro de la JD
   aprueba el PR en GitHub.
7. Tras esa aprobación, se hace **Squash and merge** del PR hacia `main`. El merge hace que los
   cambios entren en vigor y que se publiquen los PDF actualizados en unos minutos.

> Para previsualizar cambios antes de abrir un PR, la rama **`develop`** genera una copia en
> `backup.documentos.speedcubingspain.org` (usuario + contraseña).

---

## Editar un documento existente

Lo más cómodo, sin instalar nada, desde el navegador:

1. En GitHub, entra en el repositorio y abre el archivo `.md` que quieres cambiar.
2. Pulsa el **lápiz** ✏️ (arriba a la derecha, "Edit this file").
3. Haz los cambios.
4. Abajo, en **"Commit changes"**:
   - Escribe una descripción corta del cambio.
   - Marca **"Create a new branch for this commit and start a pull request"**.
   - Pulsa **"Propose changes"**.
5. En la pantalla siguiente, pulsa **"Create pull request"** cuando el cambio esté listo para revisión.
6. Espera al check de «Validar documentos» y sigue el proceso de revisión y aprobación descrito arriba.

Si prefieres trabajar en local: actualiza `main`, crea una rama nueva, edita, ejecuta las
comprobaciones que correspondan, haz `git push` de la rama y abre el PR desde GitHub.

---

## Añadir un documento nuevo

1. Crea un archivo `.md` en el repositorio, en la raíz o dentro de una subcarpeta (fuera de
   `docs/`, `assets/`, `bin/` y `OldDocs/`). El nombre del archivo será el nombre del PDF.
2. Si otros documentos van a enlazar a este, añade su **alias** en
   [`assets/documentos.map`](../assets/documentos.map) (ver ["A otros documentos"](#a-otros-documentos));
   si el archivo está en una subcarpeta, inclúyela en la ruta del alias.
3. Abre un Pull Request como en el proceso de arriba cuando el documento esté listo para revisión.

Desde el navegador: en GitHub, botón **"Add file" → "Create new file"**, escribe el nombre con
`.md` al final, pega el contenido, y sigue el mismo flujo de commit → nueva rama → PR.

---

## Estructura de carpetas

Puedes organizar los documentos en subcarpetas. La estructura se respeta en los PDFs generados
(así están organizados ahora mismo `politicas/` y `reglamentos/`).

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

> Si mueves un documento a otra carpeta (o de la raíz a una carpeta), actualiza también su ruta
> en `assets/documentos.map` — ver la nota en ["A otros documentos"](#a-otros-documentos).

---

## Archivos que NO se convierten

- `README.md`
- Cualquier `.md` dentro de `docs/`, `assets/`, `bin/`, `OldDocs/` o `.github/`

---

## Eliminar un documento

Desde el navegador: abre el archivo `.md` en GitHub → botón **"..."** (arriba a la derecha) →
**"Delete file"** → commit a una rama nueva → Pull Request.

En local: `git rm "Nombre del documento.md"`, commit en una rama, push y PR.

> El PDF desaparece de `documentos.speedcubingspain.org` en el siguiente build tras el merge a
> `main`. Quita también su alias de `assets/documentos.map` si lo tenía.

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
- **Colores**: los del logo de la AES — azul `#01356e`, rojo `#e30613`, amarillo `#ffe100`
  (los documentos originales en `.docx` no tenían paleta propia). Los hipervínculos van en un
  azul más vivo (`#0060c0`), en negrita y subrayados, para que se distingan del texto.
- **Sin tabla de contenidos**.

La estética vive en `assets/`:

| Archivo                     | Para qué                                                        |
| --------------------------- | --------------------------------------------------------------- |
| `style.css`                 | todos los estilos (colores, tipografía, cabecera, pie, portada) |
| `header.html`               | plantilla de la cabecera corriente                              |
| `footer.html`               | contenido del pie (org + contacto + web)                        |
| `documentos.map`            | alias de los documentos para las referencias cruzadas           |
| `AES-LOGO_2020_P_H_col.png` | logo horizontal (cabecera)                                      |
| `AES-LOGO_2020_P_V_col.png` | logo vertical (portada)                                         |
| `aes-logo.svg`              | emblema para el atajo `{logo}` dentro de los documentos         |
| `fonts/`                    | la fuente Montserrat (OFL)                                      |

---

## Formato del documento

Markdown estándar:

```markdown
# Título principal <!-- se usa como título de la portada -->

## Sección

Texto normal, **negrita**, *cursiva*.

- Elemento de lista
- Otro elemento

| Columna 1 | Columna 2 |
| --------- | --------- |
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
... siguiendo el [Reglamento de Régimen Interno](aes:interno).

... como recoge el [artículo 5 del RRI](aes:interno:5).

... en el [Capítulo I de la Política de Colaboración y Material](aes:colab:cap:I).
```

| Sintaxis              | Enlaza a                                             |
| --------------------- | ---------------------------------------------------- |
| `aes:<alias>`         | el PDF de ese documento                              |
| `aes:<alias>:<N>`     | el Artículo N de ese documento                       |
| `aes:<alias>:cap:<X>` | el Capítulo X (romano en mayúscula) de ese documento |

Los alias disponibles están en `assets/documentos.map`. Cada línea es `alias = destino`:

```
interno = Reglamento de Régimen Interno de la AES
colab   = politicas/Política de Colaboración y Material de la AES
```

**Si el documento está dentro de una carpeta** (como `politicas/` o `reglamentos/`), el destino
lleva la carpeta delante, tal cual, sin la extensión `.md` — es la ruta del archivo desde la raíz
del repositorio. Si mueves un documento de carpeta, actualiza aquí su ruta.

Para añadir un documento nuevo, añade también su alias aquí. Igual que antes, si el alias no
existe, si su ruta no coincide con ningún archivo o si el artículo destino no existe, el build
**falla**.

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
