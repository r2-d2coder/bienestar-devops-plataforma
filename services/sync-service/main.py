import os
import hashlib
import uuid
import json
from fastapi import FastAPI, UploadFile, File, HTTPException, status
import psycopg2
import boto3
#from botocore.client import Config
from boto3.session import Config
import pika

app = FastAPI(title="Bienestar Sync Service", version="1.0.0")

# Carga de variables de entorno
DB_USER = os.getenv("DB_USER", "bienestar_user").strip().replace('"', '').replace("'", "")
DB_PASSWORD = os.getenv("DB_PASSWORD", "bienestar_password").strip().replace('"', '').replace("'", "")
DB_DB = os.getenv("DB_DB", "bienestar_db").strip().replace('"', '').replace("'", "")
DB_HOST = os.getenv("DB_HOST", "postgres_db").strip().replace('"', '').replace("'", "")

MINIO_ENDPOINT = os.getenv("MINIO_ENDPOINT", "http://minio-s3:9000").strip().replace('"', '').replace("'", "")
MINIO_ROOT_USER = os.getenv("MINIO_ROOT_USER", "minio_admin").strip().replace('"', '').replace("'", "")
MINIO_ROOT_PASSWORD = os.getenv("MINIO_ROOT_PASSWORD", "minio_secret_password").strip().replace('"', '').replace("'", "")

RABBITMQ_HOST = os.getenv("RABBITMQ_HOST", "rabbitmq-queue").strip().replace('"', '').replace("'", "").replace('\r', '').replace('\n', '')
RABBITMQ_USER = os.getenv("RABBITMQ_USER", "guest").strip().replace('"', '').replace("'", "")
RABBITMQ_PASSWORD = os.getenv("RABBITMQ_PASSWORD", "guest").strip().replace('"', '').replace("'", "")
# Inicialización de clientes externos
def get_db_connection():
    return psycopg2.connect(host=DB_HOST, database=DB_DB, user=DB_USER, password=DB_PASSWORD)

def get_s3_client():
    return boto3.client(
        's3',
        endpoint_url=MINIO_ENDPOINT,
        aws_access_key_id=MINIO_ROOT_USER,
        aws_secret_access_key=MINIO_ROOT_PASSWORD,
        config=Config(signature_version='s3v4'),
        region_name='us-east-1'
    )

@app.post("/sync/upload", status_code=status.HTTP_201_CREATED)
async def upload_dataset(dataset_name: str, file: UploadFile = File(...)):
    # 1. Generar Correlation ID para trazabilidad integral exigida por el banco
    correlation_id = str(uuid.uuid4())
    
    # Leer el contenido del archivo
    contents = await file.read()
    if not contents:
        raise HTTPException(status_code=400, detail="El archivo está vacío o corrupto.")
    
    # 2. Calcular Checksum MD5 para control de duplicados
    md5_hash = hashlib.md5(contents).hexdigest()
    file_size = len(contents)
    version_tag = f"v_{uuid.uuid4().hex[:8]}"
    s3_key = f"{dataset_name}/{version_tag}_{file.filename}"
    
    conn = None
    try:
        conn = get_db_connection()
        cursor = conn.cursor()
        
        # Verificar duplicados mediante el MD5 único en Base de Datos
        cursor.execute("SELECT id FROM dataset_versions WHERE checksum_md5 = %s", (md5_hash,))
        if cursor.fetchone():
            raise HTTPException(status_code=409, detail=f"Archivo duplicado detectado (MD5: {md5_hash}). Abortando carga.")
        
        # 3. Almacenar el archivo en MinIO (Bucket: recibidos)
        s3 = get_s3_client()
        s3.put_object(Bucket="recibidos", Key=s3_key, Body=contents)
        
        # 4. Registrar en PostgreSQL (dataset_versions y pipeline_jobs)
        cursor.execute(
            """
            INSERT INTO dataset_versions (dataset_name, version_tag, s3_path, file_size_bytes, checksum_md5, status)
            VALUES (%s, %s, %s, %s, %s, 'RECEIVED') RETURNING id;
            """,
            (dataset_name, version_tag, s3_key, file_size, md5_hash)
        )
        version_id = cursor.fetchone()[0]
        
        cursor.execute(
            """
            INSERT INTO pipeline_jobs (correlation_id, dataset_version_id, global_status)
            VALUES (%s, %s, 'PENDING') RETURNING id;
            """,
            (correlation_id, version_id)
        )
        job_id = cursor.fetchone()[0]
        
        # Registrar primer paso del pipeline (SYNC)
        cursor.execute(
            """
            INSERT INTO pipeline_steps (job_id, step_name, started_at, ended_at, status)
            VALUES (%s, 'SYNC', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP, 'SUCCESS');
            """,
            (job_id,)
        )
        conn.commit()
        
        # 5. Publicar evento en RabbitMQ para activar el siguiente servicio (quality-service)
        credentials = pika.PlainCredentials(RABBITMQ_USER, RABBITMQ_PASSWORD)
        #rabbitmq_conn = pika.BlockingConnection(pika.ConnectionParameters(host=RABBITMQ_HOST))
        rabbitmq_conn = pika.BlockingConnection(pika.ConnectionParameters(host=RABBITMQ_HOST, credentials=credentials))
        channel = rabbitmq_conn.channel()
        channel.queue_declare(queue='dataset_sync_events', durable=True)
        
        event_payload = {
            "correlation_id": correlation_id,
            "job_id": job_id,
            "dataset_version_id": version_id,
            "s3_key": s3_key,
            "dataset_name": dataset_name
        }
        
        channel.basic_publish(
            exchange='',
            routing_key='dataset_sync_events',
            body=json.dumps(event_payload),
            properties=pika.BasicProperties(delivery_mode=2) # Mensaje persistente
        )
        rabbitmq_conn.close()
        
        return {
            "message": "Sincronización exitosa. Archivo registrado en la capa de persistencia.",
            "correlation_id": correlation_id,
            "dataset_version_id": version_id,
            "md5": md5_hash,
            "s3_path": f"recibidos/{s3_key}"
        }
        
    except psycopg2.Error as db_err:
        if conn: conn.rollback()
        raise HTTPException(status_code=500, detail=f"Error en persistencia: {str(db_err)}")
    except Exception as e:
        if conn: conn.rollback()
        raise e
    finally:
        if conn: conn.close()

@app.get("/health")
def health_check():
    return {"status": "healthy", "service": "sync-service"}