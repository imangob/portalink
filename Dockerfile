# App web de Portalink (Flutter) servida con Nginx.
# Se construye con:  docker compose build   (ver README, sección Docker)

# Versión oficial de Flutter con la que se compila (Linux x86_64).
ARG FLUTTER_VERSION=3.50.1

# ---- Etapa 1: descargar y descomprimir Flutter ----
FROM alpine:3.22 AS flutter_sdk
ARG FLUTTER_VERSION
RUN wget -qO- "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz" \
    | tar -xJ -C /opt

# ---- Etapa 2: compilar la app para web ----
# La imagen de Dart ya trae git, curl, unzip y certificados.
FROM dart:3.14 AS compilar
COPY --from=flutter_sdk /opt/flutter /opt/flutter
RUN git config --global --add safe.directory /opt/flutter
ENV PATH="/opt/flutter/bin:${PATH}" \
    FLUTTER_SUPPRESS_ANALYTICS=true
RUN flutter config --no-analytics && flutter precache --web

WORKDIR /app
# Primero solo las dependencias: así Docker reutiliza esta capa si no cambian.
COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get
COPY . .

# PORTALINK_SERVIDOR=/ : la app llama a /api en la misma dirección desde la
# que se abrió; Nginx lo manda al contenedor "api".
ARG PORTALINK_TOKEN=
RUN flutter build web --release --no-web-resources-cdn \
      --dart-define=PORTALINK_SERVIDOR=/ \
      --dart-define=PORTALINK_TOKEN=${PORTALINK_TOKEN}

# ---- Etapa 3: solo Nginx con los archivos compilados ----
FROM nginx:1.28-alpine
COPY docker/nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=compilar /app/build/web /usr/share/nginx/html
EXPOSE 80
