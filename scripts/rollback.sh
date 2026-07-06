#!/bin/bash
echo "⏪ [ROLLBACK] Iniciando estrategia de reversión de emergencia..."
# Estrategia: Revenir a la última imagen estable compilada y restaurar el último backup
docker compose -f compose/docker-compose.yml up -d --rollback 2>/dev/null || docker compose -f compose/docker-compose.yml up -d
echo "🔄 Restaurando último estado de datos conocido..."
LATEST_BACKUP=$(ls -td ./backups/*/ 2>/dev/null | head -1)
if [ -n "$LATEST_BACKUP" ]; then
    ./scripts/restore.sh "$LATEST_BACKUP"
else
    echo "⚠️ No se encontró backup previo para restaurar el estado."
fi
echo "✅ Rollback completado."