#!/bin/bash

# Configuração do arquivo de log
#LOG_FILE="/logs/monitor_disco_$(uname -n).log"
LOG_FILE="/shared/monitor_disco_$(uname -n).log"

# Função para formatar o timestamp
function timestamp() {
    date +"%Y-%m-%d %H:%M:%S"
}

  echo "date_time;disk_usage;disk_usage_percent" >> $LOG_FILE
# Loop infinito para monitorar os recursos
while true
do

# Coleta as informações de uso da disco:
     disk=$(df -P /)
     disk_usage=$(echo "$disk" | awk 'NR==2 {print $3}')
     disk_usage_percent=$(echo "$disk" | awk 'NR==2 {print $5}')

# Registra as informações no arquivo de log
    echo "$(timestamp);$disk_usage;$disk_usage_percent" >> $LOG_FILE

# Espera 60 segundos antes de coletar as informações novamente
    sleep 60

 # criar comand especificosmonitorar processos
done
