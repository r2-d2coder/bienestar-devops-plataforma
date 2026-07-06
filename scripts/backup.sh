#!/bin/bash
set -e

echo "======================================================================="
echo "💾 [BACKUP] Iniciando Respaldo Completo de la Plataforma On-Premise"
echo "======================================================================="

# Cargar variables de entorno si existen
if [ -f .env ]; then
    export $(cat .env | grep -v '#' | xargs)
fi

DB_USER=${DB_USER:-"bienestar_user"}
DB_DB=${DB_DB:-"bienestar_db"}
BACKUP_DIR="./backups/$(date +%Y%m%d_%H%M%S)"

# Crear directorio de respaldos
mkdir -p "$BACKUP_DIR"

echo "📝 1. Respaldando Base de Datos PostgreSQL..."
docker exec bienestar_postgres pg_dump -U "$DB_USER" -d "$DB_DB" -F c -b -v > "$BACKUP_DIR/postgres_metadata.dump"

echo "📦 2. Respaldando Objetos Críticos en MinIO..."
# Asumiendo que el volumen local de MinIO está en ./data/minio o similar.
# Si usas volúmenes nombrados de Docker, lo extraemos montando temporalmente.
if [ -d "./volumes/minio_data" ]; then
    tar -czf "$BACKUP_DIR/minio_objects.tar.gz" -C ./volumes/minio_data .
else
    echo "🔄 MinIO usa volúmenes internos. Extrayendo mediante un contenedor auxiliar..."
    docker run --rm --volumes-from bienestar_minio -v "$(pwd)/$BACKUP_DIR":/backup alpine tar -czf /backup/minio_objects.tar.gz -C /data .
fi

echo "-----------------------------------------------------------------------"
echo "✅ ¡Respaldo completado exitosamente!"
echo "📂 Ubicación: $BACKUP_DIR"
echo "======================================================================="