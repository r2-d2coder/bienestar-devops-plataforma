import os
import sys
import time
import json
import pika
import psycopg2
import boto3
from botocore.client import Config

# --- CONFIGURACIÓN DE ENTORNO ---
SERVICE_NAME = os.getenv("CONTAINER_NAME", "bienestar_worker")
DB_HOST = os.getenv("DB_HOST", "bienestar_postgres")
DB_USER = os.getenv("DB_USER", "postgres")
DB_PASSWORD = os.getenv("DB_PASSWORD", "postgres")
DB_DB = os.getenv("DB_DB", "bienestar_db")
QUEUE_HOST = os.getenv("QUEUE_HOST", "bienestar_rabbitmq")

# Mapeo de Colas según la fase
QUEUE_INPUTS = {
    "bienestar_quality_service": "quality_queue",
    "bienestar_transform_service": "transform_queue",
    "bienestar_train_service": "train_queue"
}

INPUT_QUEUE = QUEUE_INPUTS.get(SERVICE_NAME, "quality_queue")

print(f"🚀 [{SERVICE_NAME}] Iniciando consumidor asíncrono en la cola '{INPUT_QUEUE}'...", flush=True)

# --- EMULACIÓN DE PROCESAMIENTO POR FASE ---
def procesar_fase(fase, dataset_id, correlation_id):
    print(f"⚙️ [{SERVICE_NAME}] [ID: {correlation_id}] Procesando Fase: {fase} para Dataset ID: {dataset_id}", flush=True)
    time.sleep(2) # Simulación de cómputo/I-O
    
    # Conexión rápida a la base de datos para actualizar estado del Job/Dataset
    try:
        conn = psycopg2.connect(host=DB_HOST, user=DB_USER, password=DB_PASSWORD, dbname=DB_DB)
        cursor = conn.cursor()
        
        if fase == "QUALITY":
            # Control de Calidad: Actualiza a procesando transformación
            cursor.execute(
                "UPDATE datasets SET status = 'quality_passed', updated_at = NOW() WHERE id = %s;", 
                (dataset_id,)
            )
            proxima_cola = "transform_queue"
            
        elif fase == "TRANSFORM":
            # Transformación: Mueve estado y prepara entrenamiento
            cursor.execute(
                "UPDATE datasets SET status = 'transformed', updated_at = NOW() WHERE id = %s;", 
                (dataset_id,)
            )
            proxima_cola = "train_queue"
            
        elif fase == "TRAIN":
            # Entrenamiento: Finaliza ciclo de vida con éxito
            cursor.execute(
                "UPDATE datasets SET status = 'completed', updated_at = NOW() WHERE id = %s;", 
                (dataset_id,)
            )
            # Registrar métricas dummy en la tabla de auditoría/experimentos
            cursor.execute(
                "INSERT INTO metrics (dataset_id, loss, accuracy, duration_seconds) VALUES (%s, 0.02, 0.98, 120);" ,
                (dataset_id,)
            )
            proxima_cola = None
            
        conn.commit()
        cursor.close()
        conn.close()
        return proxima_cola
    except Exception as e:
        print(f"❌ Error en Persistencia de la fase {fase}: {str(e)}", flush=True)
        return None

# --- MANEJO DE MENSAJES RABBITMQ ---
def callback(ch, method, properties, body):
    try:
        evento = json.loads(body)
        dataset_id = evento.get("dataset_id")
        correlation_id = evento.get("correlation_id") or "N/A"
        
        # Determinar qué fase le toca ejecutar a este contenedor
        fase_actual = "QUALITY"
        if SERVICE_NAME == "bienestar_transform_service":
            fase_actual = "TRANSFORM"
        elif SERVICE_NAME == "bienestar_train_service":
            fase_actual = "TRAIN"
            
        # Ejecutar lógica y obtener siguiente paso del pipeline
        siguiente_paso = procesar_fase(fase_actual, dataset_id, correlation_id)
        
        # Si hay un paso consecutivo, propagar el evento por la cola
        if siguiente_paso:
            ch.basic_publish(
                exchange='',
                routing_key=siguiente_paso,
                body=json.dumps(evento),
                properties=pika.BasicProperties(delivery_mode=2) # Mensaje Persistente
            )
            print(f"➡️ [{SERVICE_NAME}] Evento enviado con éxito a '{siguiente_paso}'", flush=True)
        else:
            print(f"🏁 [{SERVICE_NAME}] Ciclo de procesamiento completado exitosamente para ID: {correlation_id}.", flush=True)
            
        ch.basic_ack(delivery_tag=method.delivery_tag)
        
    except Exception as e:
        print(f"❌ Error procesando mensaje: {str(e)}", flush=True)
        # Re-encolar en caso de un fallo transitorio de infraestructura
        ch.basic_nack(delivery_tag=method.delivery_tag, requeue=True)

# --- BUCLE DE CONEXIÓN ROBUSTA ---
while True:
    try:
        connection = pika.BlockingConnection(pika.ConnectionParameters(host=QUEUE_HOST))
        channel = connection.channel()
        
        # Asegurar que las colas existan de manera tolerante a fallas
        channel.queue_declare(queue=INPUT_QUEUE, durable=True)
        
        channel.basic_qos(prefetch_count=1)
        channel.basic_consume(queue=INPUT_QUEUE, on_message_callback=callback)
        
        channel.start_consuming()
    except pika.exceptions.AMQPConnectionError:
        print("⏳ Esperando conexión con RabbitMQ...", flush=True)
        time.sleep(5)
    except KeyboardInterrupt:
        print("🛑 Deteniendo worker de forma controlada.", flush=True)
        sys.exit(0)