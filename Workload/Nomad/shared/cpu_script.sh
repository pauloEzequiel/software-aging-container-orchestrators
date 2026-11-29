#!/bin/bash

# Configuração do arquivo de log
#LOG_FILE="/logs/monitor_$(uname -n)_cpu.log"
LOG_FILE="/shared/monitor_$(uname -n)_cpu.log"

# Função para formatar o timestamp
function timestamp() {
    date +"%Y-%m-%d %H:%M:%S"
}
 echo "date_time; cpu_usage; usr; nice; sys; iowait; soft" >> $LOG_FILE
# Loop infinito para monitorar os recursos
while true
do
# Coleta as informações de uso da CPU:
    cpu_usage=$(top -b -n 1 | grep "Cpu(s)" | awk '{print $2}')
    cpu=$(mpstat | grep all)
    usr=$(echo $cpu | awk '{print $4}')
    nice=$(echo $cpu | awk '{print $5}')
    sys=$(echo $cpu | awk '{print $6}')
    iowait=$(echo $cpu | awk '{print $7}')
    soft=$(echo $cpu | awk '{print $9}')

# Registra as informações no arquivo de log
    echo "$(timestamp); $cpu_usage; $usr; $nice; $sys; $iowait; $soft" >> $LOG_FILE

    # Espera 60 segundos antes de coletar as informações novamente
    sleep 60

done
