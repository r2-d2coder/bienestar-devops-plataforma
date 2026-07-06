# 🏋️ Reporte de Pruebas de Carga y Benchmark

## 1. Objetivo del Test
Evaluar el comportamiento, resiliencia y consumo de recursos de la arquitectura On-Premise bajo una inyección masiva y concurrente de datasets, simulando la acumulación de trabajos en la cola de mensajería (RabbitMQ).

## 2. Configuración de la Prueba
- **Herramienta:** Script de Bash nativo (`bench_test.sh`) simulando concurrencia asíncrona mediante subprocesos en segundo plano.
- **Carga de Estrés:** 25 peticiones POST concurrentes simultáneas.
- **Payload:** Datasets crudos de ventas con mutación dinámica de firmas MD5 para forzar el procesamiento completo de pipelines individuales.

## 3. Métricas de Consumo Obtenidas
Durante el pico máximo de concurrencia e inyección, la infraestructura Docker reportó los siguientes consumos estables:

| Contenedor | % CPU Máximo | Memoria Utilizada / Límite | % Memoria | Estado |
| :--- | :---: | :---: | :---: | :---: |
| `bienestar_orchestrator` | 0.05% | 22.4 MiB / 500 MiB | 4.48% | Healthy |
| `bienestar_sync_service` | 0.16% | 41.16 MiB / 400 MiB | 10.29% | Healthy |
| `bienestar_postgres` | 0.00% | 28.56 MiB / 1 GiB | 2.79% | Healthy |
| `bienestar_rabbitmq` | 0.22% | 148.7 MiB / 1 GiB | 14.52% | Healthy |
| `bienestar_minio` | 0.04% | 95.64 MiB / 1 GiB | 9.34% | Healthy |

## 4. Conclusiones y Diagnóstico de la Cola
1. **Control de Concurrencia:** La arquitectura desacoplada evitó cuellos de botella en la API de sincronización. Las peticiones HTTP respondieron con éxito y los archivos se guardaron inmediatamente en MinIO.
2. **Capacidad de Desahogo:** RabbitMQ acumuló las tareas de forma segura de modo que el orquestador (`bienestar_orchestrator`) procesara secuencialmente las fases `QUALITY`, `TRANSFORM` y `TRAIN` paso a paso sin saturar la memoria RAM del host.