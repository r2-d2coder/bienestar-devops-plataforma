#!/bin/bash
echo "🚀 [DEPLOY] Desplegando en entorno de STAGING..."
./scripts/pipeline_local.sh
docker compose -f compose/docker-compose.yml up -d
echo "✅ Despliegue en STAGING finalizado con éxito."