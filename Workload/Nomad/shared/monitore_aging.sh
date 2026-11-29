#!/bin/bash

pids=()

sudo ./cpu_script.sh &
pids+=($!)

sudo ./disco_script.sh &
pids+=($!)

sudo ./memoria_script.sh &
pids+=($!)

sudo ./monitor_proc.sh simulate_aging &
pids+=($!)

sudo ./monitor_pmap_script.sh simulate_aging &
pids+=($!)

./start_systemtap.sh &
pids+=($!)

trap "echo 'Encerrando...'; sudo kill ${pids[*]}; exit" SIGINT SIGTERM
wait


