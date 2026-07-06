FROM python:3.10-alpine

# Establecer el directorio de trabajo dentro del contenedor
WORKDIR /app

# Instalar dependencias del sistema necesarias para psycopg2 (compilación de Postgres)
RUN apk add --no-cache gcc musl-dev postgresql-dev

# Copiar e instalar los requerimientos de Python
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copiar el resto del código del orquestador
COPY main.py .

# Ejecutar el script automáticamente al arrancar el contenedor
CMD ["python", "main.py"]