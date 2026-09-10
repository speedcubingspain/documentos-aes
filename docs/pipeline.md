# Pipeline de documentos — documentos-aes

> Actualizado: septiembre 2026

## Visión general

```
Autor
   │ Pull Request hacia main
   ▼
GitHub Actions (.github/workflows/pr-build.yml)
   └── Compila los PDF y marca el PR ✅/❌ (no publica)   ← validación previa
   │
   │ merge / push a develop o main
   ▼
Jenkins (AES-Documentos)   [webhook de GitHub]
   ├── docker build de aes-docs-builder + bin/build.sh   (pandoc + WeasyPrint, estética AES)
   ├── develop → /home/deploy/documentos/backup/   (backup.documentos.speedcubingspain.org, con auth)
   └── main    → /home/deploy/documentos/public/   → documentos.speedcubingspain.org
                                                          │
                                                     K3s Nginx (namespace docs)
```

---

## Ramas

| Rama      | Destino en VPS                        | URL pública                                      | Acceso          |
|-----------|---------------------------------------|--------------------------------------------------|-----------------|
| `develop` | `/home/deploy/documentos/backup/`     | `backup.documentos.speedcubingspain.org`         | Usuario+contraseña |
| `main`    | `/home/deploy/documentos/public/`     | `documentos.speedcubingspain.org`                | Público         |

Los cambios entran por **Pull Request hacia `main`**. GitHub Actions valida el PR (compila los
PDF, no publica). El despliegue lo hace Jenkins al hacer merge/push.

---

## Validación en Pull Requests — GitHub Actions

`.github/workflows/pr-build.yml` se ejecuta en cada PR hacia `main` o `develop` (y a mano con
"Run workflow"):

1. `docker build` de la imagen.
2. `bin/build.sh` — si algo falla (referencia rota, Markdown inválido…), el check sale en **rojo**.
3. Sube los PDF generados como artefacto `documentos-pdf` (descargable desde el PR para revisar).

No publica nada; es solo la red de seguridad previa al merge.

---

## Archivos excluidos de la conversión

El pipeline **no convierte** a PDF:
- `README.md`
- Cualquier `.md` dentro de `docs/`, `assets/`, `bin/`, `OldDocs/` o `.github/`

El resto de archivos `.md` en el repositorio sí se convierten.

---

## Conversión

**Herramientas**: `pandoc` (Markdown → HTML) + `WeasyPrint` (HTML → PDF).
**Imagen Docker**: `aes-docs-builder`, del `Dockerfile` del repo (`python:3.12-slim-bookworm` +
`pandoc` + `weasyprint`; Montserrat va en `assets/fonts/`). Lleva la label
`org.speedcubingspain.project=documentos-aes` para que el pipeline limpie solo sus imágenes.

**Script**: `bin/build.sh`, por cada `.md`:
1. Normaliza a NFC y quita el BOM.
2. Inyecta anclas `{#articulo-N}` / `{#capitulo-x}` en los encabezados.
3. Expande los atajos `wca{}` / `wcadoc{}`.
4. `bin/refs.py` — resuelve y **valida** las referencias `aes:` (mismo documento y a otros, vía
   `assets/documentos.map`). Si una referencia apunta a algo que no existe, **el build falla**.
5. Antepone la portada + inyecta la cabecera y el pie corrientes.
6. pandoc → HTML, WeasyPrint → PDF en `output/` (respeta subcarpetas).

**Estética** (`assets/`): portada con logo + título, cabecera (título + logo + línea azul), pie
(org + contacto/web + nº de página + línea roja), fuente Montserrat. Sin tabla de contenidos.
Inspirada en `thewca/wca-documents` (carpeta `edudoc`).

**Variables**: `PUBLIC_BASE_URL` (base de las URL de las referencias entre documentos; por
defecto `https://documentos.speedcubingspain.org`), `OUTPUT_DIR`.

La imagen se cachea entre builds; solo se reconstruye si cambia el `Dockerfile`. El `docker build`
va envuelto en `retry(3)` por si Docker Hub da un timeout transitorio.

---

## Infraestructura en el VPS

### Directorios

```
/home/deploy/documentos/
  public/    ← contenido de main (servido públicamente)
  backup/    ← contenido de develop (solo backup)
```

### Kubernetes (namespace docs)

| Recurso    | Nombre         | Detalles                                              |
|------------|----------------|-------------------------------------------------------|
| Deployment | `docs`         | `nginx:alpine` con `hostPath` a `public/`             |
| Service    | `docs`         | Puerto 80                                             |
| Ingress    | `docs`         | `documentos.speedcubingspain.org` — TLS prod          |
| Secret     | `docs-backup-auth` | `.htpasswd` para autenticación básica             |
| Deployment | `docs-backup`  | `nginx:alpine` con `hostPath` a `backup/` + basic auth |
| Service    | `docs-backup`  | Puerto 80                                             |
| Ingress    | `docs-backup`  | `backup.documentos.speedcubingspain.org` — TLS prod   |

### Terraform

El módulo `infra/modules/docs/` en el repositorio `be.speedcubingspain` gestiona todos los recursos de Kubernetes. Se aplica automáticamente cuando el pipeline del BE se ejecuta.

---

## Jenkins

**Job**: `AES-Documentos`
**Ramas monitorizadas**: `*/develop`, `*/main`
**Trigger**: webhook de GitHub (`https://jenkins.speedcubingspain.org/github-webhook/`)

### Credenciales necesarias

| ID                  | Uso                      |
|---------------------|--------------------------|
| `github-user-token` | Clonar el repositorio    |
| `slack-webhook`     | Notificaciones a Slack (configurado a nivel global del plugin) |

### Notificaciones de Slack

El pipeline avisa en el canal **`#99_despliegues`** (config global del plugin Slack de Jenkins,
workspace `speedcubingspain`) al **iniciar** el build, al **publicar/actualizar backup** con éxito
y si **falla**. Solo para las ramas `develop` y `main`. Mismo estilo que el resto de pipelines de
la AES.

### Stages

| Stage              | Condición      | Acción                                              |
|--------------------|----------------|----------------------------------------------------|
| Checkout           | siempre        | Clona el repo y detecta la rama                     |
| Convertir MD a PDF | siempre        | `docker build` de `aes-docs-builder` (con `retry`) + `bin/build.sh` |
| Publicar — main    | rama `main`    | Copia PDFs a `public/` (borra los que ya no están)  |
| Backup — develop   | rama `develop` | Copia PDFs a `backup/`                              |

El bloque `post { always }` borra el `output/` y hace `prune` de los contenedores e imágenes
Docker **de este proyecto** (filtrando por la label), para no llenar el disco del host.

---

## Problema conocido: Docker-in-Docker

Jenkins corre dentro de un contenedor Docker. Cuando lanza contenedores hijos (pandoc, alpine), los paths de volúmenes deben ser rutas del **host real**, no del contenedor Jenkins.

Solución implementada: el pipeline inspecciona el contenedor `jenkins` para traducir `/var/jenkins_home` a su ruta real en el host (`/var/lib/docker/volumes/jenkins_home/_data`).

```groovy
def volumeSource = sh(
  script: "docker inspect jenkins --format '{{range .Mounts}}{{if eq .Destination \"/var/jenkins_home\"}}{{.Source}}{{end}}{{end}}'",
  returnStdout: true
).trim()
env.HOST_WS = env.WORKSPACE.replace('/var/jenkins_home', volumeSource)
```
