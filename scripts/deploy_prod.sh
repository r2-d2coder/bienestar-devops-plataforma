#!/bin/bash
echo "🚀 [DEPLOY] Desplegando en entorno de PRODUCCIÓN..."
./scripts/pipeline_local.sh
docker compose -f compose/docker-compose.yml up -d --force-recreate
echo "✅ Despliegue en PRODUCCIÓN finalizado con éxito."