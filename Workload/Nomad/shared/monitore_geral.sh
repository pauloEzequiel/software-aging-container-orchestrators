#!/bin/bash

pids=()

sudo ./cpu_script.sh &
pids+=($!)

sudo ./disco_script.sh &
pids+=($!)

sudo ./memoria_script.sh &
pids+=($!)

sudo ./monitor_proc.sh containerd &
pids+=($!)

sudo ./monitor_proc.sh dockerd &
pids+=($!)

sudo ./monitor_proc.sh nomad &
pids+=($!)

sudo ./monitor_proc.sh consul &
pids+=($!)

sudo ./monitor_proc.sh java &
pids+=($!)

sudo ./monitor_proc.sh docker-proxy &
pids+=($!)

sudo ./monitor_proc.sh docker &
pids+=($!)

sudo ./monitor_proc.sh mysqld &
pids+=($!)

sudo ./monitor_proc.sh containerd-shim &
pids+=($!)

sudo ./monitor_proc.sh netns &
pids+=($!)

sudo ./monitor_proc.sh cron &
pids+=($!)

sudo ./monitor_proc.sh beam.smp &
pids+=($!)

sudo ./monitor_proc.sh postgres &
pids+=($!)

sudo ./monitor_proc.sh systemd &
pids+=($!)

sudo ./monitor_proc.sh erl_child_setup &
pids+=($!)

sudo ./monitor_proc.sh multipathd &
pids+=($!)

sudo ./monitor_proc.sh redis-server &
pids+=($!)

sudo ./monitor_pmap_script.sh containerd &
pids+=($!)

sudo ./monitor_pmap_script.sh dockerd &
pids+=($!)

sudo ./monitor_pmap_script.sh nomad &
pids+=($!)

sudo ./monitor_pmap_script.sh consul &
pids+=($!)

sudo ./monitor_pmap_script.sh java &
pids+=($!)

sudo ./monitor_pmap_script.sh docker-proxy &
pids+=($!)

sudo ./monitor_pmap_script.sh docker &
pids+=($!)

sudo ./monitor_pmap_script.sh mysqld &
pids+=($!)

sudo ./monitor_pmap_script.sh containerd-shim &
pids+=($!)

sudo ./monitor_pmap_script.sh netns &
pids+=($!)

sudo ./monitor_pmap_script.sh cron &
pids+=($!)

sudo ./monitor_pmap_script.sh beam.smp &
pids+=($!)

sudo ./monitor_pmap_script.sh postgres &
pids+=($!)

sudo ./monitor_pmap_script.sh systemd &
pids+=($!)

sudo ./monitor_pmap_script.sh erl_child_setup &
pids+=($!)

sudo ./monitor_pmap_script.sh multipathd &
pids+=($!)

sudo ./monitor_pmap_script.sh redis-server &
pids+=($!)

./start_systemtap.sh &
pids+=($!)

trap "echo 'Encerrando...'; sudo kill ${pids[*]}; exit" SIGINT SIGTERM
wait


