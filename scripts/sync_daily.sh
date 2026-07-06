#!/bin/bash
set -e

echo "======================================================================="
echo "📥 Ejecutando Sincronización Diaria de Datasets"
echo "======================================================================="

# Validar que se pasen los parámetros requeridos
if [ -z "$1" ] || [ -z "$2" ]; then
    echo "❌ Error: Faltan parámetros obligatorios."
    echo "Uso: ./scripts/sync_daily.sh <nombre_dataset> <ruta_archivo_csv>"
    echo "Ejemplo: ./scripts/sync_daily.sh ventas data/ventas_diarias.csv"
    exit 1
fi

DATASET_NAME=$1
FILE_PATH=$2

# Validar si el archivo local existe
if [ ! -f "$FILE_PATH" ]; then
    echo "❌ Error: El archivo local '$FILE_PATH' no existe."
    exit 1
fi

echo "🚀 Enviando dataset '$DATASET_NAME' al servicio de sincronización..."
echo "📦 Archivo: $FILE_PATH"
echo "-----------------------------------------------------------------------"

# Realizar la petición POST multipart/form-data a la API de FastAPI
RESPONSE=$(curl -s -w "\n%{http_code}" -X POST "http://localhost:8000/v1/sync/upload?dataset_name=${DATASET_NAME}" \
  -H "accept: application/json" \
  -H "Content-Type: multipart/form-data" \
  -F "file=@${FILE_PATH}")

# Separar el cuerpo de la respuesta del código HTTP
HTTP_BODY=$(echo "$RESPONSE" | sed '$d')
HTTP_STATUS=$(echo "$RESPONSE" | tail -n1)

echo "📊 Respuesta del Servidor (HTTP $HTTP_STATUS):"
echo "$HTTP_BODY"
echo "-----------------------------------------------------------------------"

if [ "$HTTP_STATUS" -eq 201 ]; then
    echo "✅ Sincronización completada exitosamente en la capa base."
else
    echo "❌ Error en el proceso de carga. Verifique el estado del archivo o duplicados."
    exit 1
fi
echo "======================================================================="