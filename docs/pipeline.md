# Pipeline de documentos — documentos-aes

> Actualizado: Junio 2026

## Visión general

```
Desarrollador
   │ git push → develop / main
   ▼
GitHub (documentos-aes)
   │ webhook
   ▼
Jenkins (AES-Documentos)
   ├── Convierte .md → .pdf  (pandoc/extra, xelatex)
   ├── develop → /home/deploy/documentos/backup/   (sin URL pública)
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

---

## Archivos excluidos de la conversión

El pipeline **no convierte** a PDF:
- `README.md`
- Cualquier `.md` dentro de la carpeta `docs/`

El resto de archivos `.md` en el repositorio sí se convierten.

---

## Conversión

**Herramienta**: `pandoc/extra` (imagen Docker)
**Motor PDF**: `xelatex`
**Configuración**:
- Márgenes: 2.5 cm
- Tamaño de fuente: 11pt

Los PDFs se generan respetando la estructura de carpetas del repositorio.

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

### Stages

| Stage              | Condición      | Acción                                    |
|--------------------|----------------|-------------------------------------------|
| Checkout           | siempre        | Clona el repo y detecta la rama           |
| Convertir MD a PDF | siempre        | `pandoc/extra` convierte todos los `.md`  |
| Publicar — main    | rama `main`    | Copia PDFs a `public/`                    |
| Backup — develop   | rama `develop` | Copia PDFs a `backup/`                    |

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
