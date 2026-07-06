#!/bin/bash
set -e

# Obtener la ruta del directorio raíz del proyecto (un nivel arriba de donde está este script)
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "======================================================================="
echo "🚀 Iniciando Despliegue de la Plataforma Bienestar DevOps"
echo "======================================================================="

# 1. Verificar prerrequisitos
echo "🔍 Verificando prerrequisitos del sistema..."
if ! command -v docker &> /dev/null; then
    echo "❌ Error: Docker no está instalado o no se encuentra en el PATH."
    exit 1
fi

# 2. Configuración local a partir de .env.example
echo "🔐 Configurando variables de entorno locales..."
if [ ! -f "$PROJECT_DIR/.env" ]; then
    cp "$PROJECT_DIR/.env.example" "$PROJECT_DIR/.env"
    echo "✅ Archivo .env local generado a partir de .env.example."
    echo "⚠️  [NOTA] En producción, reemplace los valores genéricos en su archivo .env."
else
    echo "ℹ️  El archivo .env ya existe. Omitiendo generación automática."
fi

# 3. Levantar los servicios pasándole las rutas absolutas correctas
echo "🐳 Levantando servicios de infraestructura locales..."
docker compose \
  --project-directory "$PROJECT_DIR" \
  --env-file "$PROJECT_DIR/.env" \
  -f "$PROJECT_DIR/compose/docker-compose.yml" \
  up -d

echo "======================================================================="
echo "✅ Infraestructura base iniciada correctamente."
echo "======================================================================="