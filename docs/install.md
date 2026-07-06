# Guía de Instalación - Plataforma Bienestar DevOps

Este repositorio contiene la arquitectura completa, unificada y autocontenida de la plataforma. Toda la configuración de microservicios, bases de datos y el API Gateway se inicializa de forma local sin dependencias externas al directorio del proyecto.

## 📋 Prerrequisitos
* Windows 10/11 con **WSL2 (Ubuntu)**.
* **Docker Desktop** con la opción "WSL Integration" habilitada para tu distribución.
* **Git** instalado en WSL2.

## 🚀 Pasos para la Revisión

### 1. Clonar el repositorio
```bash
git clone https://github.com/r2-d2coder/bienestar-devops-plataforma.git
cd bienestar-devops-plataforma

2. Configurar el entorno
Crea el archivo de variables de entorno a partir de la plantilla base:

cp .env.example .env

3. Asignar permisos de ejecución
Asegura que todos los scripts automatizados de la suite de DevOps tengan permisos correctos en Linux:

chmod +x scripts/*.sh

4. Desplegar la infraestructura multinivel
Ejecuta el orquestador principal para crear las redes aisladas, volúmenes e iniciar los 15 contenedores:

./scripts/up.sh

Nota: Verifique que el log final concluya con la confirmación: [+] up 15/15 y el mensaje de éxito en verde.

5. Ejecutar Pipeline de Validación (Smoke Tests)
Para comprobar el ruteo del API Gateway (bienestar_gateway), la persistencia y la escucha de eventos asíncronos en los servicios de Ciencia de Datos, ejecute:

./scripts/pipeline_local.sh

🛑 Apagado Limpio
Para detener el entorno y liberar los recursos de red y memoria de Docker:

./scripts/down.sh

---

## 🧪 Pruebas y Validación del Sistema
Para ejecutar el laboratorio interactivo de pruebas, validar el control de duplicados, auditar la base de datos y comprobar los mecanismos de autoreparación ante fallos, consulte la [Guía de Ejemplos de Interacción (examples.md)](examples.md).