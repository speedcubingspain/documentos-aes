# Imagen para convertir los documentos .md de la AES en PDF.
# Solo contiene las herramientas: bin/ y assets/ se montan en tiempo de ejecución,
# de modo que editar documentos no invalida la caché de la imagen.
FROM python:3.12-slim-bookworm

# Marca de este proyecto: permite que el pipeline limpie SOLO sus propias
# imágenes y contenedores en el daemon Docker compartido del host.
LABEL org.speedcubingspain.project="documentos-aes"

# pandoc + librerías nativas que necesita WeasyPrint (Pango, Harfbuzz, ...).
# fonts-dejavu-core queda como fuente de reserva para caracteres sin glifo;
# Montserrat va incluida en el repo (assets/fonts/) y se carga vía @font-face.
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      pandoc \
      libpango-1.0-0 \
      libpangoft2-1.0-0 \
      libharfbuzz0b \
      libffi8 \
      fonts-dejavu-core \
      fontconfig \
 && rm -rf /var/lib/apt/lists/*

# WeasyPrint moderno desde PyPI (soporta variables CSS, calc(), etc.),
# en vez de la versión antigua de Debian.
RUN pip install --no-cache-dir "weasyprint==66.0"

RUN fc-cache -f

WORKDIR /data

CMD ["bash", "bin/build.sh"]
