#!/bin/bash

echo "======================================================================="
echo "⚙️ [REPAIR] Iniciando script de recuperación automática de Jobs"
echo "======================================================================="

# Cargar variables de entorno para conectarnos a las redes locales
if [ -f .env ]; then
    export $(cat .env | grep -v '#' | xargs)
fi

# Ejecutamos lógica en Python embebida dentro del orquestador para tener acceso a BD y RabbitMQ
docker exec -e PYTHONUNBUFFERED=1 -i bienestar_orchestrator python3 << 'EOF'
import os
import sys
import json
import pika
import psycopg2

try:
    # 1. Conectar a PostgreSQL
    conn = psycopg2.connect(
        host=os.getenv("DB_HOST", "postgres_db"),
        user=os.getenv("DB_USER", "bienestar_user"),
        password=os.getenv("DB_PASSWORD", "bienestar_password"),
        database=os.getenv("DB_DB", "bienestar_db")
    )
    cursor = conn.cursor()

    # 2. Buscar jobs estancados o fallidos
    cursor.execute("""
        SELECT j.id, j.correlation_id, j.dataset_version_id, j.global_status, v.s3_path 
        FROM pipeline_jobs j
        JOIN dataset_versions v ON j.dataset_version_id = v.id
        WHERE j.global_status IN ('FAILED', 'pending', 'queued')
        ORDER BY j.updated_at DESC;
    """)
    failed_jobs = cursor.fetchall()

    if not failed_jobs:
        print("💡 No se encontraron Jobs estancados o con estado de falla que requieran reparación.")
        sys.exit(0)

    print(f"🔍 Se encontraron {len(failed_jobs)} Jobs que requieren atención. Re-encolando...")

    # 3. Conectar a RabbitMQ para re-inyectar los eventos
    credentials = pika.PlainCredentials(
        os.getenv("RABBITMQ_USER", "guest").strip().replace('"', ''),
        os.getenv("RABBITMQ_PASSWORD", "guest").strip().replace('"', '')
    )
    connection = pika.BlockingConnection(pika.ConnectionParameters(
        host=os.getenv("QUEUE_HOST", "rabbitmq-queue"),
        credentials=credentials
    ))
    channel = connection.channel()

    # Asegurarnos de que la cola exista
    channel.queue_declare(queue='dataset_sync_events', durable=True)

    for job in failed_jobs:
        job_id, correlation_id, version_id, current_status, s3_path = job
        print(f"\n🛠️ Reparando Job ID: {job_id} | Correlation ID: {correlation_id}")
        print(f"   ↳ Estado actual: {current_status} | Versión Dataset: {version_id}")

        # Cambiar el estado en la base de datos a 'queued' para que el pipeline se reinicie limpiamente
        cursor.execute("""
            UPDATE pipeline_jobs 
            SET global_status = 'queued', updated_at = NOW() 
            WHERE id = %s;
        """, (job_id,))
        
        # Construir el payload estándar esperado por el orquestador
        payload = {
            "type_job": "DATA_PIPELINE",
            "job_id": job_id,
            "dataset_version_id": version_id,
            "correlation_id": correlation_id,
            "s3_path": s3_path,
            "attempt_number": 1,
            "source_service": "repair_script"
        }

        # Publicar el mensaje de vuelta en la cola de RabbitMQ
        channel.basic_publish(
            exchange='',
            routing_key='dataset_sync_events',
            body=json.dumps(payload),
            properties=pika.BasicProperties(
                delivery_mode=2,  # Hacer el mensaje persistente
                correlation_id=correlation_id
            )
        )
        print(f"   📥 Mensaje re-inyectado con éxito en 'dataset_sync_events'.")

    # Confirmar cambios en Postgres
    conn.commit()
    cursor.close()
    conn.close()
    connection.close()
    print("\n🌟 Procesamiento de reparación finalizado de forma exitosa.")

except Exception as e:
    print(f"💥 Error crítico durante la reparación: {str(e)}")
    sys.exit(1)
EOF

if [ $? -eq 0 ]; then
    echo "======================================================================="
    echo "✅ [REPAIR] El script de reparación terminó correctamente."
    echo "======================================================================="
else
    echo "======================================================================="
    echo "❌ [REPAIR] Ocurrió un fallo al intentar reparar los jobs."
    echo "======================================================================="
fi