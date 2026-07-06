# 🌐 Diseño de Redes y Puertos (Networking)

Para dar cumplimiento estricto a las restricciones de aislamiento del examen, los contenedores no se ejecutan en una red plana. Se implementa una topología segmentada basada en responsabilidades de tráfico.

## 1. Topología de Redes Implementada

### A. `edge_net` (Capa de Frontera)
- **Propósito:** Canalizar el tráfico externo hacia la plataforma.
- **Componentes conectados:** `bienestar_sync_service` (Exclusivamente en su puerto público).

### B. `app_net` (Capa de Aplicación e Intercambio)
- **Propósito:** Interconexión interna entre las APIs, colas y el orquestador backend.
- **Componentes conectados:** `bienestar_sync_service`, `bienestar_orchestrator`, `bienestar_rabbitmq`.

### C. `data_net` (Capa de Datos y Almacenamiento)
- **Propósito:** Aislar y proteger los motores de persistencia relacional y de objetos.
- **Componentes conectados:** `bienestar_orchestrator`, `bienestar_sync_service`, `bienestar_postgres`, `bienestar_minio`.

## 2. Matriz de Exposición de Puertos Abiertos hacia el Host

| Servicio | Puerto Interno | Puerto Host (Público) | Justificación | Estado de Seguridad |
| :--- | :---: | :---: | :--- | :---: |
| `bienestar_sync_service` | `8000` | `8000` | Punto de entrada único para la inyección diaria de datasets de ventas, inventarios y clientes. | **Abierto** |
| `bienestar_postgres` | `5432` | *Ninguno* | Protegido dentro de `data_net`. Solo accesible por las aplicaciones backend autorizadas. | **Aislado** |
| `bienestar_rabbitmq` | `5672` | *Ninguno* | Intercambio interno de mensajes de la cola. Protegido contra accesos no autorizados desde el host. | **Aislado** |
| `bienestar_minio` | `9000` | *Ninguno* | Almacenamiento local interno accesible solo por SDKs internas a través de la red del cluster. | **Aislado** |