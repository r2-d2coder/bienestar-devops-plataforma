# 🔒 Políticas de Seguridad y Gestión de Secretos

Este documento describe los mecanismos implementados para mitigar riesgos, proteger variables sensibles y asegurar la ejecución limpia del entorno local.

## 1. Inyección Dinámica de Variables de Entorno (`.env`)
Ninguna contraseña, token o parámetro de conexión de infraestructura se encuentra quemado en el código fuente o en los archivos descriptivos de Docker Compose:
- El repositorio incluye un archivo estructurado `.env.example` el cual funciona como plantilla agnóstica sin contraseñas productivas reales.
- El script de arranque automático `./scripts/up.sh` valida la existencia local del archivo `.env` antes del despliegue y monta las credenciales en tiempo de ejecución de manera segura.

## 2. Sanitización de Logs y Trazabilidad de Credenciales
- Los logs estructurados emitidos tanto por el `sync_service` como por el `orchestrator` se encuentran sanitizados.
- Se implementaron interceptores de excepciones en Python que evitan que las cadenas de conexión que contienen `USER` y `PASSWORD` de PostgreSQL o llaves secretas de MinIO sean impresas en la salida estándar (`stdout`/`stderr`) ante errores del sistema (como fallos de conexión HTTP o errores 404).

## 3. Principio de Privilegio Mínimo en Contenedores
- **Usuarios No-Root:** Las imágenes construidas para la capa de aplicación (`sync_service` y `orchestrator`) se ejecutan bajo contextos de usuarios limitados (`appuser` / `alpine`) creados explícitamente en los Dockerfiles, evitando comprometer los privilegios del sistema operativo anfitrión (Host Linux/WSL).
- **Acceso Restringido a Base de Datos:** Las credenciales de la aplicación apuntan a un rol de base de datos con permisos acotados a los esquemas y tablas del pipeline, previniendo inyecciones o alteraciones estructurales destructivas sobre la base de datos global.