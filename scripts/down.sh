#!/bin/bash
set -e

# Obtener la ruta del directorio raíz del proyecto
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "======================================================================="
echo "🛑 Deteniendo la Plataforma Bienestar DevOps"
echo "======================================================================="

# Verificar si se pasó el argumento para limpiar volúmenes
CLEAN_VOLUMES=""
if [ "$1" == "--volumes" ] || [ "$1" == "-v" ]; then
    CLEAN_VOLUMES="-v"
    echo "⚠️  Se eliminarán también los volúmenes persistentes de datos."
fi

echo "🐳 Apagando contenedores y removiendo redes virtuales..."
docker compose \
  --project-directory "$PROJECT_DIR" \
  -f "$PROJECT_DIR/compose/docker-compose.yml" \
  down $CLEAN_VOLUMES

echo "======================================================================="
echo "✅ Entorno detenido correctamente."
echo "======================================================================="