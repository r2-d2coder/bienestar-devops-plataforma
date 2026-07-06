# 📸 Registro de Evidencias de Operación y Casos de Uso

Este documento recopila las pruebas de ejecución y el comportamiento del sistema ante los escenarios requeridos por la evaluación técnica.

## 1. Ejecución de `up.sh` y Estado de los Servicios
El stack arranca de forma nativa aislando los componentes base y exponiendo únicamente la capa de entrada.

**Comando:**
```bash
./scripts/up.sh
./scripts/status.sh

=======================================================================
📊 [STATUS] Verificando Estado de la Plataforma On-Premise
=======================================================================

📦 1. Estado de los Contenedores y Healthchecks:
-----------------------------------------------------------------------
bienestar_orchestrator   Up 31 minutes
bienestar_sync_service   Up 31 minutes             0.0.0.0:8000->8000/tcp, [::]:8000->8000/tcp
bienestar_postgres       Up 4 hours (healthy)      5432/tcp
bienestar_rabbitmq       Up 4 hours (healthy)      4369/tcp, 5671-5672/tcp, 15671-15672/tcp, 15691-15692/tcp, 25672/tcp
bienestar_minio          Up 57 minutes (healthy)   9000/tcp

📈 2. Consumo de Recursos (Límites y Uso Actual):
-----------------------------------------------------------------------
bienestar_orchestrator   0.00%     22.2MiB / 500MiB    4.44%
bienestar_sync_service   0.17%     38.5MiB / 400MiB    9.63%
bienestar_postgres       1.92%     29.56MiB / 1GiB     2.89%
bienestar_rabbitmq       0.32%     149.2MiB / 1GiB     14.57%
bienestar_minio          1.56%     96.07MiB / 1GiB     9.38%
=======================================================================

./scripts/smoke_test.sh

=======================================================================
🚀 [SMOKE TEST] Iniciando Verificación de Disponibilidad de la Plataforma
=======================================================================
🔍 Verificando conectividad con el Servicio de Sincronización...
✅ Intento 1: ¡Conexión exitosa! El servicio respondió con HTTP 200.
-----------------------------------------------------------------------
🌟 SUCESS: La plataforma pasó las pruebas de humo iniciales.
=======================================================================

Logs del Orquestador (bienestar_orchestrator):

📥 [ORQUESTRADOR] ¡Nuevo evento recibido desde RabbitMQ!
🆔 Correlation ID: c72ff558-a6e4-4b20-a2a5-1b83a1d22561
🔢 Version ID:      8
📦 Ruta S3 Final a procesar: ventas/v_7c80cdc7_ventas_agosto.csv

🔍 Ejecutando Paso: QUALITY...
🎯 Archivo localizado con éxito en MinIO -> Bucket: 'recibidos'
✅ Paso QUALITY completado exitosamente.

⚡ Ejecutando Paso: TRANSFORM...
✅ Paso TRANSFORM completado. Archivo movido a bucket 'procesados'.

🤖 Ejecutando Paso: TRAIN...
✅ Paso TRAIN completado de manera exitosa.

🌟 ¡Pipeline E2E finalizado exitosamente para este dataset!

Logs de Recuperación en Tiempo Real:

📥 [ORQUESTRADOR] ¡Nuevo evento recibido desde RabbitMQ!
🆔 Correlation ID: 3276fb50-b496-4330-b681-5274b8717598
🔢 Version ID:      6
🔍 [BD] 's3_path' llegó vacío en el evento. Recuperándolo de 'dataset_versions'...
🎯 [BD] 's3_path' recuperado con éxito: ventas/v_daab5a80_ventas_agosto.csv

./scripts/repair_failed_jobs.sh

⚙️ [REPAIR] Iniciando script de recuperación automática de Jobs
🔍 Se encontraron 3 Jobs que requieren atención. Re-encolando...

🛠️ Reparando Job ID: 7 | Correlation ID: 408133c5-30e8-4197-8372-5f69e22a48e7
   ↳ Estado actual: FAILED | Versión Dataset: 7
   📥 Mensaje re-inyectado con éxito en 'dataset_sync_events'.
...
🌟 Procesamiento de reparación finalizado de forma exitosa.

#################################
#Esta es la Versión 2 agregando nuevos servicios
# Evidencias de Despliegue y Operación - Plataforma Bienestar DevOps

## 1. Estado del Despliegue de Infraestructura Local (up.sh)
El script de orquestación principal `./scripts/up.sh` se ejecutó de forma exitosa, logrando el aprovisionamiento desacoplado de las 4 redes de aislamiento perimetral, la inicialización automática de objetos (MinIO MC buckets) y el encendido de los contenedores de procesamiento.

```text
=======================================================================
🚀 Iniciando Despliegue de la Plataforma Bienestar DevOps
=======================================================================
🔍 Verificando prerrequisitos del sistema...
🔐 Configurando variables de entorno locales...
ℹ️  El archivo .env ya existe. Omitiendo generación automática.
🐳 Levantando servicios de infraestructura locales...
[+] up 15/15
 ✔ Network ops_net                        Created                                                                                                                                                                  0.0s
 ✔ Network app_net                        Created                                                                                                                                                                  0.0s
 ✔ Network data_net                       Created                                                                                                                                                                  0.0s
 ✔ Network edge_net                       Created                                                                                                                                                                  0.0s
 ✔ Container bienestar_frontend           Started                                                                                                                                                                  0.6s
 ✔ Container bienestar_rabbitmq           Healthy                                                                                                                                                                 11.6s
 ✔ Container bienestar_minio              Healthy                                                                                                                                                                  6.2s
 ✔ Container bienestar_postgres           Healthy                                                                                                                                                                  5.7s
 ✔ Container bienestar_minio_init         Started                                                                                                                                                                  6.3s
 ✔ Container bienestar_transform_service  Started                                                                                                                                                                  6.3s
 ✔ Container bienestar_train_service      Started                                                                                                                                                                  6.3s
 ✔ Container bienestar_quality_service    Started                                                                                                                                                                  6.3s
 ✔ Container bienestar_sync_service       Started                                                                                                                                                                 11.7s
 ✔ Container bienestar_orchestrator       Started                                                                                                                                                                 11.6s
 ✔ Container bienestar_gateway            Started                                                                                                                                                                 11.7s
=======================================================================
✅ Infraestructura base iniciada correctamente.
=======================================================================

2. Verificación de Escucha Activa de los Servicios (Workers)
Los servicios backend independientes se encuentran en estado Started consumiendo de manera persistente las colas de eventos asíncronos configuradas en RabbitMQ bajo la variable de contexto correspondiente:

bienestar_quality_service: Escuchando en quality_queue.

bienestar_transform_service: Escuchando en transform_queue.

bienestar_train_service: Escuchando en train_queue.


./scripts/pipeline_local.sh

=======================================================================
🧪 [CI PIPELINE] Iniciando Validación y Pruebas del Código Local
=======================================================================
🔍 1. Validando sintaxis y estructura de compose/docker-compose.yml...
✅ Docker Compose YAML válido.

🔒 2. Escaneando secretos y variables críticas expuestas...
✅ No se encontraron patrones obvios de llaves privadas o secretos duros.

🧹 3. Ejecutando análisis estático (Lint) sobre scripts de Bash...
   • Revisando scripts/backup.sh...
   • Revisando scripts/bench_test.sh...
   • Revisando scripts/deploy_prod.sh...
   • Revisando scripts/deploy_staging.sh...
   • Revisando scripts/down.sh...
   • Revisando scripts/pipeline_local.sh...
   • Revisando scripts/repair_failed_jobs.sh...
   • Revisando scripts/reset.sh...
   • Revisando scripts/restore.sh...
   • Revisando scripts/rollback.sh...
   • Revisando scripts/smoke_test.sh...
   • Revisando scripts/status.sh...
   • Revisando scripts/sync_daily.sh...
   • Revisando scripts/up.sh...
   • Revisando scripts/verify_restore.sh...
✅ Sintaxis de scripts Bash verificada.

🚀 4. Ejecutando pruebas de humo dinámicas...
=======================================================================
🚀 [SMOKE TEST] Iniciando Verificación de Disponibilidad de la Plataforma
=======================================================================
🔍 Verificando conectividad con el Servicio de Sincronización...
✅ Intento 1: ¡Conexión exitosa! El servicio respondió con HTTP 200.
-----------------------------------------------------------------------
🌟 SUCESS: La plataforma pasó las pruebas de humo iniciales.
=======================================================================
-----------------------------------------------------------------------
🌟 SUCCESS: ¡El código local pasó todas las validaciones del pipeline!
=======================================================================

docker ps


CONTAINER ID   IMAGE                                           COMMAND                  CREATED         STATUS                   PORTS                                                                  NAMES
8c14dec9bfc7   nginx:1.25-alpine                               "/docker-entrypoint.…"   3 minutes ago   Up 3 minutes             0.0.0.0:8000->80/tcp, [::]:8000->80/tcp                                bienestar_gateway
0de5b08af5fb   bienestar-devops-plataforma-orchestrator        "python main.py"         3 minutes ago   Up 3 minutes                                                                                    bienestar_orchestrator
3aa2c53b1ed9   bienestar-devops-plataforma-sync_service        "uvicorn main:app --…"   3 minutes ago   Up 3 minutes             8000/tcp                                                               bienestar_sync_service
8ac491360b6b   bienestar-devops-plataforma-train_service       "python worker_gener…"   3 minutes ago   Up 3 minutes                                                                                    bienestar_train_service
160c16ea2631   bienestar-devops-plataforma-quality_service     "python worker_gener…"   3 minutes ago   Up 3 minutes                                                                                    bienestar_quality_service
da38f830b4db   bienestar-devops-plataforma-transform_service   "python worker_gener…"   3 minutes ago   Up 3 minutes                                                                                    bienestar_transform_service
5586dcb60172   postgres:15-alpine                              "docker-entrypoint.s…"   3 minutes ago   Up 3 minutes (healthy)   5432/tcp                                                               bienestar_postgres
bc4910aa809c   rabbitmq:3-management-alpine                    "docker-entrypoint.s…"   3 minutes ago   Up 3 minutes (healthy)   4369/tcp, 5671-5672/tcp, 15671-15672/tcp, 15691-15692/tcp, 25672/tcp   bienestar_rabbitmq
be09bc274d4f   nginx:1.25-alpine                               "/docker-entrypoint.…"   3 minutes ago   Up 3 minutes             80/tcp                                                                 bienestar_frontend
fbd4f301d5ec   minio/minio:latest                              "/usr/bin/docker-ent…"   3 minutes ago   Up 3 minutes (healthy)   9000/tcp                                                               bienestar_minio