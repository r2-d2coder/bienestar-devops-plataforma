-- Estructura de base de datos para la trazabilidad de Ciencia de Datos

-- 1. Tabla de Versiones de Datasets
CREATE TABLE IF NOT EXISTS dataset_versions (
    id SERIAL PRIMARY KEY,
    dataset_name VARCHAR(100) NOT NULL, -- ventas, inventario, clientes
    version_tag VARCHAR(50) NOT NULL,    -- ej: 20260705_v1
    s3_path VARCHAR(255) NOT NULL,       -- ruta del objeto en MinIO
    file_size_bytes BIGINT NOT NULL,
    checksum_md5 VARCHAR(32) NOT NULL,
    status VARCHAR(30) NOT NULL,         -- RECEIVED, PROCESSED, REJECTED
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT unique_checksum UNIQUE (checksum_md5) -- Evita duplicados exactos
);

-- 2. Tabla Principal de Trabajos (Jobs) Orquestados
CREATE TABLE IF NOT EXISTS pipeline_jobs (
    id SERIAL PRIMARY KEY,
    correlation_id VARCHAR(64) NOT NULL UNIQUE, -- Identificador único de trazabilidad completa
    dataset_version_id INT REFERENCES dataset_versions(id),
    started_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    global_status VARCHAR(30) NOT NULL  -- PENDING, RUNNING, COMPLETED, FAILED
);

-- 3. Tabla de Pasos Detallados del Pipeline
CREATE TABLE IF NOT EXISTS pipeline_steps (
    id SERIAL PRIMARY KEY,
    job_id INT REFERENCES pipeline_jobs(id) ON DELETE CASCADE,
    step_name VARCHAR(50) NOT NULL,     -- SYNC, QUALITY, TRANSFORM, TRAIN
    started_at TIMESTAMP NOT NULL,
    ended_at TIMESTAMP,
    status VARCHAR(30) NOT NULL,        -- SUCCESS, FAILED, RUNNING
    error_message TEXT,                  -- Captura fallas si ocurren
    output_metadata JSONB                -- Métricas del modelo o estadísticas del set
);

-- Índices optimizados para auditoría y telemetría por Correlation ID
CREATE INDEX IF NOT EXISTS idx_jobs_correlation ON pipeline_jobs(correlation_id);
CREATE INDEX IF NOT EXISTS idx_steps_job ON pipeline_steps(job_id);