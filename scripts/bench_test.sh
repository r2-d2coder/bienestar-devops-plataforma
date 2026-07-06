#!/bin/bash

echo "======================================================================="
echo "🏋️ [BENCHMARK] Iniciando Pruebas de Carga Concurrente e Inyección Masiva"
echo "======================================================================="

NUM_CONCURRENT_REQUESTS=25  # Número de envíos simultáneos
DATA_FILE="data/ventas_agosto.csv"

if [ ! -f "$DATA_FILE" ]; then
    echo "❌ Error: No se encuentra el archivo base $DATA_FILE"
    exit 1
fi

echo "🔥 1. Lanzando $NUM_CONCURRENT_REQUESTS peticiones simultáneas (Carga Concurrente)..."
echo "-----------------------------------------------------------------------"

# Función auxiliar para simular la petición de un usuario en paralelo
enviar_peticion_paralela() {
    local id=$1
    # Modificamos sutilmente el archivo local añadiendo una línea única por petición para romper el hash MD5
    local tmp_file="data/tmp_ventas_bench_${id}.csv"
    cp "$DATA_FILE" "$tmp_file"
    echo "$(date +%Y-%m-%d),Carga_Bench_Concurrente_${id},${id}.99" >> "$tmp_file"

    # Lanzamos el envío al API de forma silenciosa
    local response=$(curl -s -X 'POST' \
      'http://localhost:8000/v1/datasets/sync' \
      -H 'accept: application/json' \
      -H 'Content-Type: multipart/form-data' \
      -F "dataset_type=ventas" \
      -F "file=@${tmp_file}")
    
    # Extraer correlation_id para reportar
    local corr_id=$(echo "$response" | grep -o '"correlation_id":"[^"]*' | grep -o '[^"]*$')
    echo "📬 Hilo #$id enviado. Correlation ID asignado: $corr_id"
    
    # Limpiar archivo temporal
    rm -f "$tmp_file"
}

# Detonador asíncrono
for i in $(seq 1 $NUM_CONCURRENT_REQUESTS); do
    enviar_peticion_paralela "$i" &
done

# Esperamos a que todos los hilos terminen de enviar las ráfagas
wait

echo "-----------------------------------------------------------------------"
echo "✅ Ráfaga inicial inyectada en RabbitMQ."
echo "📊 2. Revisando acumulación de mensajes y consumo de recursos en tiempo real..."
echo "-----------------------------------------------------------------------"

sleep 2
./scripts/status.sh

echo -e "\n🌟 Prueba de carga completada. Revisa los logs del orquestador para validar la secuenciación."
echo "======================================================================="