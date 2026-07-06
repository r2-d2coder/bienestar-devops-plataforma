#!/bin/bash
set -e

BACKUP_PATH=$1

if [ -z "$BACKUP_PATH" ]; then
    echo "❌ Error: Debes especificar la ruta de la carpeta del backup."
    echo "Uso: ./scripts/restore.sh ./backups/YYYYMMDD_HHMMSS"
    exit 1
fi

echo "======================================================================="
echo "⏪ [RESTORE] Iniciando Restauración desde: $BACKUP_PATH"
echo "======================================================================="

if [ -f .env ]; then
    export $(cat .env | grep -v '#' | xargs)
fi

DB_USER=${DB_USER:-"bienestar_user"}
DB_DB=${DB_DB:-"bienestar_db"}

echo "🗑️ 1. Limpiando Base de Datos actual..."
docker exec bienestar_postgres psql -U "$DB_USER" -d "$DB_DB" -c "DROP SCHEMA public CASCADE; CREATE SCHEMA public;"

echo "📝 2. Restaurando esquema y metadatos en PostgreSQL..."
docker exec -i bienestar_postgres pg_restore -U "$DB_USER" -d "$DB_DB" -v < "$BACKUP_PATH/postgres_metadata.dump"

echo "📦 3. Restaurando objetos en MinIO..."
if [ -d "./volumes/minio_data" ]; then
    rm -rf ./volumes/minio_data/*
    tar -xzf "$BACKUP_PATH/minio_objects.tar.gz" -C ./volumes/minio_data/
else
    docker run --rm --volumes-from bienestar_minio -v "$(pwd)/$BACKUP_PATH":/backup alpine sh -c "rm -rf /data/* && tar -xzf /backup/minio_objects.tar.gz -C /data"
fi

# Reiniciar servicios afectados para refrescar conexiones
docker restart bienestar_orchestrator bienestar_sync_service

echo "-----------------------------------------------------------------------"
echo "✅ ¡Restauración física completada exitosamente!"
echo "======================================================================="