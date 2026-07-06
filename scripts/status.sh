#!/bin/bash

echo "======================================================================="
echo "📊 [STATUS] Verificando Estado de la Plataforma On-Premise"
echo "======================================================================="

# 1. Comprobar estado general de contenedores y sus healthchecks
echo -e "\n📦 1. Estado de los Contenedores y Healthchecks:"
echo "-----------------------------------------------------------------------"
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}" | grep -E "bienestar_|Names"

# 2. Comprobar uso de recursos del stack
echo -e "\n📈 2. Consumo de Recursos (Límites y Uso Actual):"
echo "-----------------------------------------------------------------------"
docker stats --no-stream --format "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.MemPerc}}" | grep "bienestar_"

echo "======================================================================="