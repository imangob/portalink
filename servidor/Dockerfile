# Servidor de PDF de Portalink compilado a un ejecutable nativo.

# ---- Etapa 1: compilar ----
FROM dart:3.14 AS compilar
WORKDIR /app
COPY pubspec.yaml pubspec.lock ./
RUN dart pub get
COPY . .
RUN dart compile exe bin/servidor.dart -o bin/servidor

# ---- Etapa 2: imagen mínima, solo el ejecutable ----
FROM scratch
COPY --from=compilar /runtime/ /
COPY --from=compilar /app/bin/servidor /app/bin/servidor
ENV PORTALINK_DOCUMENTOS=/documentos \
    PORTALINK_PUERTO=8080
EXPOSE 8080
CMD ["/app/bin/servidor"]
