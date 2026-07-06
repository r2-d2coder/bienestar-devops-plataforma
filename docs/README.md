
## 🚀 Despliegue e Instalación
Para poner en marcha la plataforma multinivel de 15 contenedores en tu entorno local, configurar las variables de entorno y validar el arranque, sigue la [Guía de Instalación Detallada (install.md)](install.md).

# 🚀 Plataforma On-Premise para Ciencia de Datos (E2E Pipeline)

## 1. Descripción de la Solución
Esta plataforma resuelve de manera integral y desacoplada la ingesta, control de calidad, transformación e instrumentación de modelos de Ciencia de Datos bajo una arquitectura dirigida por eventos (EDA) y desplegada de manera 100% On-Premise. 

A través de un microservicio de ingesta base (`bienestar_sync_service`), un broker de mensajería (`bienestar_rabbitmq`), un motor de persistencia relacional (`bienestar_postgres`), almacenamiento de objetos compatible con S3 (`bienestar_minio`) y un worker automatizado (`bienestar_orchestrator`), el sistema mitiga de manera resiliente el procesamiento de archivos duplicados, corruptos o payloads incompletos, manteniendo una trazabilidad exhaustiva mediante `Correlation IDs`.

---

## 2. Requisitos del Entorno
Para el correcto despliegue local de la solución, asegúrese de contar con las siguientes herramientas en su entorno (Recomendado WSL2 en Windows con distribución Ubuntu, o Linux Nativo):
- **Docker Engine:** v24.0.0 o superior
- **Docker Compose:** v2.20.0 o superior (Soporte nativo para variables de entorno compuestas)
- **Bash Shell:** v5.0 o superior (Requerido para la ejecución segura de scripts de orquestación y bloques embebidos)
- **Utilidades del Host:** `curl` (para pruebas de humo e ingesta) y `sed` / `xargs` (para procesamiento de variables)

---

## 3. Instrucciones de Instalación y Despliegue
1. Clone este repositorio localmente.
2. Cree su archivo de configuración de entorno basándose en la plantilla provista:
   ```bash
   cp .env.example .env


Levante la plataforma completa de forma automática con un único comando:

./scripts/up.sh

4. Comandos Principales (Suite de Scripts /scripts)
La administración y el ciclo de vida del stack se operan de manera centralizada mediante los siguientes comandos nativos:

./scripts/up.sh: Compila e inicia todos los contenedores y configuraciones de red.

./scripts/down.sh: Detiene y remueve los contenedores de la plataforma sin afectar volúmenes de datos.

./scripts/status.sh: Audita la salud global (healthy), puertos expuestos y el consumo exacto de CPU y Memoria por contenedor.

./scripts/sync_daily.sh <dataset_type> <file_path>: Inyecta manualmente un archivo csv local al pipeline de datos de manera síncrona.

./scripts/repair_failed_jobs.sh: Examina la base de datos y re-encola de forma segura en RabbitMQ cualquier job estancado o fallido.

5. URLs y Puertos de la Plataforma
Siguiendo las restricciones estrictas de seguridad de la arquitectura, los componentes internos de datos y colas están completamente aislados del host. Solo se expone la capa de frontera:

Servicio de Ingesta (Sync Service): http://localhost:8000

Documentación Interactiva OpenAPI (Swagger): http://localhost:8000/docs

Nota: PostgreSQL (5432), RabbitMQ (5672) y MinIO (9000) operan exclusivamente dentro de sus redes internas (data_net y app_net), reduciendo la superficie de ataque.

6. Credenciales de Prueba (Entorno Local)
Las credenciales por defecto inyectadas en tiempo de ejecución a través del archivo .env para la intercomunicación de servicios son:

PostgreSQL DB: bienestar_db | Usuario: bienestar_user | Password: bienestar_password

MinIO Root Access: User: minioadmin | Password: minioadmin

RabbitMQ Credentials: User: guest | Password: guest

7. Ejecución de Pruebas (CI y Carga)
Pipeline de Integración Local: Valida la sintaxis de Docker Compose, scripts de Bash, secretos y disponibilidad del servicio.

./scripts/pipeline_local.sh

Pruebas de Humo (Smoke Tests): Verificación veloz de la disponibilidad HTTP.

./scripts/smoke_test.sh

Pruebas de Carga y Estrés (Benchmark): Simula una inyección asíncrona concurrente de 25 peticiones concurrentes para medir la respuesta de la cola bajo presión:

./scripts/bench_test.sh

8. Procedimiento de Limpieza Profunda (Reset)
Si requiere restaurar la plataforma a su estado inicial para una nueva revisión limpia, ejecute:

./scripts/reset.sh

Este comando purga las tablas de PostgreSQL, reinicia las secuencias de IDs a 1, vacía por completo las colas de RabbitMQ y limpia los buckets de MinIO, manteniendo los servicios vivos y listos para operar inmediatamente sin necesidad de reconstruir imágenes.

---

## 🧪 Pruebas y Validación del Sistema
Para ejecutar el laboratorio interactivo de pruebas, validar el control de duplicados, auditar la base de datos y comprobar los mecanismos de autoreparación ante fallos, consulte la [Guía de Ejemplos de Interacción (examples.md)](examples.md).