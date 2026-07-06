FROM python:3.10-alpine

WORKDIR /app

# Instalar dependencias del sistema necesarias para compilar librerías de Postgres
RUN apk add --no-cache gcc musl-dev postgresql-dev libffi-dev

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY main.py .

# Práctica estricta de seguridad: Ejecución non-root
RUN adduser -D bienestar_user_app
USER bienestar_user_app

EXPOSE 8000

CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]