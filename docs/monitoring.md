# 📊 Estrategia de Monitoreo y Observabilidad

## 1. Monitoreo Activo de Infraestructura
- El estado físico de los contenedores se audita a través del healthcheck nativo implementado en Docker Compose, el cual ejecuta consultas internas periódicas (`pg_isready` para Postgres, `rabbitmq-diagnostics` para la cola, y `mc ready` para MinIO).
- Las métricas de consumo en caliente se extraen utilizando la API de telemetría de Docker a través de nuestro componente `./scripts/status.sh`.

## 2. Trazabilidad de Logs por Correlation ID
- Cada archivo ingerido genera un identificador único global `Correlation ID` (UUIDv4) en la capa del `sync_service`.
- Este ID se propaga en los metadatos de RabbitMQ y es heredado por el orquestador.
- Para rastrear el ciclo de vida completo de una sincronización específica y diagnosticar en qué punto falló, el administrador puede realizar una búsqueda cruzada filtrando los logs del contenedor:
  ```bash
  docker logs bienestar_orchestrator 2>&1 | grep "TU_CORRELATION_ID"