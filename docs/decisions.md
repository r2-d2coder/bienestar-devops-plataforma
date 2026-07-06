# 🧠 Registro de Decisiones de Arquitectura (ADR)

## 1. Desacoplamiento de Procesamiento mediante Trabajadores Asíncronos
- **Contexto:** El procesamiento de grandes volúmenes de datos e IA interrumpe y ralentiza las respuestas HTTP síncronas si se procesan directamente en la API.
- **Decisión:** Se implementó un patrón de arquitectura dirigida por eventos (EDA) utilizando RabbitMQ como broker persistente y un orquestador en segundo plano dedicado exclusivamente a ejecutar el pipeline de datos.

## 2. Resiliencia de Metadatos ante Mensajes Incompletos
- **Contexto:** Durante las pruebas físicas, se detectó que los payloads de eventos asíncronos en colas pueden carecer de atributos opcionales (ej: `s3_path` llegó como `None`).
- **Decisión:** Se programó una estrategia de *fallback* (respaldo) en el orquestador utilizando el `dataset_version_id`. Si el evento viene incompleto, el orquestador realiza una consulta directa a PostgreSQL (`dataset_versions`) para recuperar la ruta real, garantizando la continuidad del pipeline.

## 3. Resolución Dinámica de Almacenamiento Cruzado
- **Contexto:** Los nombres de los buckets de almacenamiento local difieren según el contexto del servicio emisor (Mapeos crudos vs. relativos).
- **Decisión:** Se implementó una lógica de Head-Object secuencial en `boto3`. El orquestador evalúa el prefijo de la cadena y si el bucket directo reporta un código de error 404, conmuta de forma transparente al bucket raíz configurado (`recibidos`), evitando desplomes inesperados en producción.