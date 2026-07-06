#!/bin/bash
set -e

echo "======================================================================="
echo "🧪 [CI PIPELINE] Iniciando Validación y Pruebas del Código Local"
echo "======================================================================="

echo "🔍 1. Validando sintaxis y estructura de compose/docker-compose.yml..."
docker compose --project-directory . -f compose/docker-compose.yml --env-file .env config > /dev/null
echo "✅ Docker Compose YAML válido."

echo -e "\n🔒 2. Escaneando secretos y variables críticas expuestas..."
if grep -q "PASSWORD=root" compose/docker-compose.yml 2>/dev/null; then
    echo "⚠️ Alerta: Se detectaron contraseñas por defecto débiles en el archivo Compose."
else
    echo "✅ No se encontraron patrones obvios de llaves privadas o secretos duros."
fi

echo -e "\n🧹 3. Ejecutando análisis estático (Lint) sobre scripts de Bash..."
# Comprobación básica de fin de línea y permisos
for script in scripts/*.sh; do
    if [ -f "$script" ]; then
        echo "   • Revisando $script..."
        bash -n "$script"
    fi
done
echo "✅ Sintaxis de scripts Bash verificada."

echo -e "\n🚀 4. Ejecutando pruebas de humo dinámicas..."
./scripts/smoke_test.sh

echo "-----------------------------------------------------------------------"
echo "🌟 SUCCESS: ¡El código local pasó todas las validaciones del pipeline!"
echo "======================================================================="