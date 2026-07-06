#!/bin/bash

echo "======================================================================="
echo "🚀 [SMOKE TEST] Iniciando Verificación de Disponibilidad de la Plataforma"
echo "======================================================================="

# Tiempo de espera máximo para que el servicio responda
MAX_ATTEMPTS=5
ATTEMPT=1
URL="http://localhost:8000/docs" # O la ruta de health de tu sync_service

echo "🔍 Verificando conectividad con el Servicio de Sincronización..."

while [ $ATTEMPT -le $MAX_ATTEMPTS ]; do
    # Realizar petición HTTP silenciosa capturando el código de estado
    STATUS_CODE=$(curl -s -o /dev/null -w "%{http_code}" "$URL" || echo "000")
    
    if [ "$STATUS_CODE" -eq 200 ] || [ "$STATUS_CODE" -eq 201 ]; then
        echo "✅ Intento $ATTEMPT: ¡Conexión exitosa! El servicio respondió con HTTP $STATUS_CODE."
        echo "-----------------------------------------------------------------------"
        echo "🌟 SUCESS: La plataforma pasó las pruebas de humo iniciales."
        echo "======================================================================="
        exit 0
    else
        echo "⚠️ Intento $ATTEMPT: El servicio no está listo (HTTP $STATUS_CODE). Reintentando en 3 segundos..."
        sleep 3
        ATTEMPT=$((ATTEMPT+1))
    fi
done

echo "-----------------------------------------------------------------------"
echo "❌ FAILURE: La plataforma no respondió tras $MAX_ATTEMPTS intentos."
echo "======================================================================="
exit 1