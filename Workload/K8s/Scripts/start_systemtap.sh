#!/bin/bash

 # Criamos um subshell/função interna para rodar o loop infinito em background
 _monitor() {
     local retry_count=0

     while true; do
         local log_file="/logs/monitor_$(uname -n)_fragmentation_${retry_count}.log"

         if [ "$retry_count" -gt 10 ]; then
             echo "Tried to start systemtap more than 10 times, skipping...."
             break
         fi

         # Executa o comando SystemTap
         # No Bash, a execução continua automaticamente se o comando falhar,
         # cumprindo o papel do 'continue_if_error=True'
         sudo stap -o "$log_file" \
              -D STP_OVERLOAD_THRESHOLD=650000000LL \
              -D STP_OVERLOAD_INTERVAL=1000000000LL \
              "/shared/scripts/fragmentation.stp"

         ((retry_count++))
         sleep 120
     done
 }

 # O '&' no final envia a função para rodar em segundo plano 
 # (equivalente ao monitoring_thread.daemon = True)
 _monitor &
 
 # Opcional: Salva o PID (Process ID) do processo em background caso precise matá-lo depois
 # echo "SystemTap iniciado em background com PID $!"
