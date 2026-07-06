Este manual describe los procedimientos operativos estándar para la administración, mantenimiento y solución de problemas en el entorno de Ciencia de Datos.

## 1. Arquitectura de Comandos Base
Todos los scripts de control se ejecutan desde la raíz del proyecto y se encuentran centralizados en la carpeta `/scripts`.

- **Levantar la plataforma completa:** `./scripts/up.sh`
- **Detener la plataforma de forma limpia:** `./scripts/down.sh`
- **Auditar salud y consumo de recursos:** `./scripts/status.sh`
- **Limpieza profunda (Reset de datos sin bajar servicios):** `./scripts/reset.sh`

---

## 2. Gestión de Errores Comunes (Troubleshooting)

### A. Los logs del Orquestador no muestran salida (`docker logs -f`)
- **Causa:** Python almacena la salida estándar en el búfer de memoria dentro de contenedores basados en Alpine Linux.
- **Solución:** Asegurar que la variable de entorno `PYTHONUNBUFFERED=1` esté configurada en el bloque del servicio dentro de `compose/docker-compose.yml`.

### B. Error 404: HeadObject en MinIO
- **Causa:** Descalce entre la ruta guardada en los metadatos de la base de datos y la clave real del objeto.
- **Solución:** El orquestador cuenta con lógica de conmutación por error (*fallback*). Si no localiza el archivo en el bucket relativo, reevalúa el almacenamiento apuntando directamente al bucket raíz de ingesta (`recibidos`).

### C. Jobs estancados con estado `FAILED`
- **Causa:** Pérdida de conectividad temporal con la base de datos o caída de MinIO durante el procesamiento.
- **Solución:** Validar la salud general con `./scripts/status.sh`. Una vez normalizados los servicios, ejecutar el script de reparación automático `./scripts/repair_failed_jobs.sh` para procesar las tareas pendientes desde la cola de mensajería sin alterar el historial.