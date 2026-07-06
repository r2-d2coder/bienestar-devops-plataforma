# ⏪ Plan de Continuidad, Respaldos y Restauración

Este documento detalla la estrategia de recuperación ante desastres físicos o corrupción lógica en la capa de persistencia y almacenamiento de objetos.

## 1. Estrategia de Respaldo (backup.sh)
El script de respaldo genera un punto de recuperación idempotente combinando el volcado binario de metadatos relacionales y la compresión del almacenamiento físico de MinIO.

**Ejecución:**
```bash
./scripts/backup.sh


Crea una carpeta estructurada dentro de ./backups/YYYYMMDD_HHMMSS/ conteniendo:

postgres_metadata.dump: Estado de esquemas, jobs, pasos y control de versiones.

minio_objects.tar.gz: Copia exacta de los archivos físicos divididos en los buckets recibidos, procesados y rechazados.

2. Procedimiento de Restauración Completa (restore.sh)
Ante un desastre o corrupción total, el script limpia el estado actual de los contenedores vivos e inyecta la instantánea histórica seleccionada.

Ejecución:

./scripts/restore.sh ./backups/20260706_021530

Flujo Interno Ejecutado:

Aplica un DROP SCHEMA public CASCADE en PostgreSQL para eliminar cualquier colisión relacional.

Re-inyecta el esquema y registros históricos a través de pg_restore.

Vacía las rutas físicas de MinIO y extrae el paquete de objetos comprimido.

Reinicia los workers de aplicación para refrescar los hilos de conexión de red.

3. Validación Cruzada de Consistencia (verify_restore.sh)
Para dar cumplimiento a las exigencias de auditoría, se cuenta con un mecanismo de validación de consistencia referencial. El script cruza cada registro de la base de datos contra la API de almacenamiento de MinIO.

Ejecución:

./scripts/verify_restore.sh

Criterio de Aceptación:

Retorna Exit Code 0 únicamente si el 100% de los archivos listados en PostgreSQL existen físicamente en los buckets de MinIO y responden exitosamente a un HeadObject.

---

Con estos archivos creados, ya tienes cubiertos:
- `bench.md`
- `decisions.md`
- `evidence.md`
- `runbook.md`
- `restore.md`