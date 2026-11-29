#!/bin/bash

# Configuração do arquivo de log
#LOG_FILE="/logs/monitor_$(uname -n)_memoria.log"
LOG_FILE="/shared/monitor_$(uname -n)_memoria.log"


# Função para formatar o timestamp
function timestamp() {
    date +"%Y-%m-%d %H:%M:%S"
}
 echo "date_time; mem_total; mem_usage; mem_free; mem_shared; mem_cache; mem_available; cached; buffer; swap" >> $LOG_FILE
# Loop infinito para monitorar os recursos
while true
do

# Coleta as informações de uso da Memória:
    mem=$(free | grep Mem)
    mem_total=$(echo $mem | awk '{printf $2}')
    mem_usage=$(echo $mem | awk '{printf $3}')
    mem_free=$(echo $mem | awk '{printf $4}')
    mem_shared=$(echo $mem | awk '{printf $5}')
    mem_cache=$(echo $mem | awk '{printf $6}')
    mem_available=$(echo $mem | awk '{printf $7}')
    cached=$(cat /proc/meminfo | grep -i Cached | sed -n '1p' | awk '{print $2}')
    buffer=$(cat /proc/meminfo | grep -i Buffers | awk '{print $2}')
    swap=$(cat /proc/meminfo | grep -i Swap | grep -i Free | awk '{print $2}')

# Registra as informações no arquivo de log
    echo "$(timestamp); $mem_total; $mem_usage; $mem_free; $mem_shared; $mem_cache; $mem_available; $cached; $buffer; $swap" >> $LOG_FILE

# Espera 60 segundos antes de coletar as informações novamente
    sleep 60
done

