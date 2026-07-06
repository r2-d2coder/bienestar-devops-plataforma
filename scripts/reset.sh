#!/bin/bash

echo "======================================================================="
echo "🧹 [RESET] Iniciando Limpieza y Reconfiguración del Entorno"
echo "======================================================================="

# Cargar variables de entorno
if [ -f .env ]; then
    export $(cat .env | grep -v '#' | xargs)
fi

DB_USER=${DB_USER:-"bienestar_user"}
DB_DB=${DB_DB:-"bienestar_db"}

echo "🗑️ 1. Purgando tablas y esquemas en PostgreSQL..."
docker exec -i bienestar_postgres psql -U "$DB_USER" -d "$DB_DB" -c "
    TRUNCATE TABLE pipeline_steps CASCADE;
    TRUNCATE TABLE pipeline_jobs CASCADE;
    TRUNCATE TABLE dataset_versions CASCADE;
    ALTER SEQUENCE dataset_versions_id_seq RESTART WITH 1;
    ALTER SEQUENCE pipeline_jobs_id_seq RESTART WITH 1;
    ALTER SEQUENCE pipeline_steps_id_seq RESTART WITH 1;
"

echo "📦 2. Vaciando almacenamiento de objetos en MinIO..."
# Usamos un contenedor temporal alpine para limpiar las carpetas de datos dentro de los buckets montados
if [ -d "./volumes/minio_data" ]; then
    find ./volumes/minio_data/recibidos/ -mindepth 1 -delete 2>/dev/null || true
    find ./volumes/minio_data/procesados/ -mindepth 1 -delete 2>/dev/null || true
    find ./volumes/minio_data/rechazados/ -mindepth 1 -delete 2>/dev/null || true
else
    docker run --rm --volumes-from bienestar_minio alpine sh -c "
        rm -rf /data/recibidos/* /data/procesados/* /data/rechazados/*
    "
fi

echo "🔌 3. Purgando colas activas en RabbitMQ..."
docker exec bienestar_rabbitmq rabbitmqadmin purge queue name=dataset_sync_events 2>/dev/null || \
docker exec bienestar_rabbitmq rabbitmqctl purge_queue dataset_sync_events

echo "🔄 4. Reiniciando servicios de aplicación para limpiar cachés..."
docker restart bienestar_orchestrator bienestar_sync_service

echo "-----------------------------------------------------------------------"
echo "✨ ¡Entorno reseteado con éxito! Listo para una nueva evaluación limpia."
echo "======================================================================="