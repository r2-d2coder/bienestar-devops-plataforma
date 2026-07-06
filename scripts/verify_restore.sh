#!/bin/bash
echo "======================================================================="
echo "🔍 [VERIFY] Iniciando verificación de consistencia Post-Restauración"
echo "======================================================================="

# Ejecutamos un script inline dentro del orquestador para cruzar Postgres vs MinIO
docker exec -i bienestar_orchestrator python3 << 'EOF'
import os
import sys
import psycopg2
import boto3

try:
    # Conexiones
    conn = psycopg2.connect(
        host=os.getenv("DB_HOST", "postgres_db"),
        user=os.getenv("DB_USER", "bienestar_user"),
        password=os.getenv("DB_PASSWORD", "bienestar_password"),
        database=os.getenv("DB_DB", "bienestar_db")
    )
    cursor = conn.cursor()
    
    s3_client = boto3.client(
        's3',
        endpoint_url=f"http://{os.getenv('S3_HOST', 'minio-s3')}:9000",
        aws_access_key_id=os.getenv("MINIO_ROOT_USER", "minioadmin").strip().replace('"', ''),
        aws_secret_access_key=os.getenv("MINIO_ROOT_PASSWORD", "minioadmin").strip().replace('"', '')
    )
    
    print("✅ 1. Verificando integridad y relaciones en Base de Datos...")
    cursor.execute("SELECT COUNT(*) FROM dataset_versions;")
    versiones = cursor.fetchone()[0]
    cursor.execute("SELECT COUNT(*) FROM pipeline_jobs;")
    jobs = cursor.fetchone()[0]
    
    print(f"📊 Registros encontrados en Metadatos: {versiones} versiones, {jobs} jobs.")
    
    print("✅ 2. Cruzando consistencia referencial con MinIO...")
    cursor.execute("SELECT id, s3_path FROM dataset_versions WHERE s3_path IS NOT NULL;")
    rows = cursor.fetchall()
    
    inconsistencias = 0
    for row in rows:
        v_id, s3_path = row[0], row[1]
        clean_path = s3_path.replace("s3://", "")
        
        # Resolver dinámicamente bucket y llave como lo hace tu orquestador
        if clean_path.startswith("recibidos/"):
            parts = clean_path.split('/', 1)
            bucket, key = parts[0], parts[1]
        else:
            bucket, key = "recibidos", clean_path
            
        try:
            s3_client.head_object(Bucket=bucket, Key=key)
        except Exception:
            print(f"❌ INCONSISTENCIA: Versión ID {v_id} referencia a {s3_path} pero NO existe en MinIO.")
            inconsistencias += 1
            
    if inconsistencias == 0:
        print("🌟 ÉXITO: Consistencia 100% íntegra entre PostgreSQL y MinIO.")
        sys.exit(0)
    else:
        print(f"⚠️ Alerta: Se encontraron {inconsistencias} discrepancias de almacenamiento.")
        sys.exit(1)

except Exception as e:
    print(f"💥 Error durante la verificación: {str(e)}")
    sys.exit(1)
EOF

if [ $? -eq 0 ]; then
    echo "======================================================================="
    echo "✅ [VERIFY] Verificación completada con éxito. El entorno es consistente."
    echo "======================================================================="
else
    echo "======================================================================="
    echo "❌ [VERIFY] Falló la verificación de consistencia."
    echo "======================================================================="
fi