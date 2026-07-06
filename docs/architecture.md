# 🏗️ Diseño de Arquitectura de la Plataforma On-Premise

Este documento detalla la arquitectura de software e infraestructura diseñada para la plataforma local de procesamiento y entrenamiento de modelos de Ciencia de Datos.

## 1. Vista General del Sistema
La plataforma está diseñada bajo un enfoque de **Arquitectura Dirigida por Eventos (EDA)** y microservicios desacoplados running de forma On-Premise a través de Docker Compose. Toda la computación, persistencia y mensajería ocurre dentro del host local sin dependencias de servicios administrados en la nube.

```text
[ Cliente / Script Sync ]
          │ (HTTP POST / Multipart)
          ▼
┌───────────────────────────┐
│  bienestar_sync_service   │ (API Gateway / Ingesta Base)
└─────────┬───────┬─────────┘
          │       │
          │       ├─────────► [ MinIO Object Storage ] (Bucket: recibidos)
          │       │
          │       └─────────► [ PostgreSQL ] (Registro de Versión de Dataset)
          ▼
   (Event Publish)
┌───────────────────────────┐
│    bienestar_rabbitmq     │ (Broker de Mensajería / Cola Persistente)
└──────────────┬────────────┘
               │
               ▼ (Event Consumer Async)
┌───────────────────────────┐
│  bienestar_orchestrator   │ (Motor de Pipelines E2E)
└─────────┬───────┬─────────┘
          │       │
          │       ├─────────► FASE 1: QUALITY (Validación en Bucket Real)
          │       ├─────────► FASE 2: TRANSFORM (Movimiento Físico a 'procesados')
          │       └─────────► FASE 3: TRAIN (Simulación de Entrenamiento)


2. Desglose de Componentes Utilizados
Capa de Entrada (Ingesta): bienestar_sync_service (FastAPI). Responsable de exponer los endpoints de sincronización, realizar la validación del esquema, inyectar archivos iniciales y calcular firmas hash (MD5).

Broker de Mensajería: bienestar_rabbitmq. Administra la cola robusta y persistente dataset_sync_events. Implementa confirmación manual de mensajes, reintentos dinámicos y aislamiento de reintentos fallidos.

Motor de Orquestación: bienestar_orchestrator (Python Async Worker). Consume los eventos de la cola de forma agnóstica, corre las etapas secuenciales (QUALITY, TRANSFORM, TRAIN) y registra la telemetría en la capa de datos.

Capa de Persistencia: bienestar_postgres. Base de datos relacional para el control granular de ejecuciones, auditoría, versiones de datasets, errores y logs de pasos completados.

Almacenamiento de Objetos: bienestar_minio. Servidor compatible con la API S3 que almacena físicamente los archivos segregados por ciclo de vida (recibidos, procesados, rechazados).