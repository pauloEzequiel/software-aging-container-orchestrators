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

sudo ./monitor_proc.sh kube-apiserver &
pids+=($!)

sudo ./monitor_proc.sh kube-controller &
pids+=($!)

sudo ./monitor_proc.sh kubelet &
pids+=($!)

sudo ./monitor_proc.sh kube-proxy &
pids+=($!)

sudo ./monitor_proc.sh kube-scheduler &
pids+=($!)

sudo ./monitor_proc.sh etcd &
pids+=($!)

sudo ./monitor_proc.sh calico-node &
pids+=($!)

sudo ./monitor_proc.sh containerd-shim &
pids+=($!)

sudo ./monitor_proc.sh coredns &
pids+=($!)

sudo ./monitor_proc.sh systemd &
pids+=($!)

sudo ./monitor_proc.sh java &
pids+=($!)

sudo ./monitor_proc.sh beam.smp &
pids+=($!)

sudo ./monitor_proc.sh redis-server &
pids+=($!)

sudo ./monitor_proc.sh snapd &
pids+=($!)

sudo ./monitor_proc.sh bird  &
pids+=($!)

sudo ./monitor_pmap_script.sh containerd &
pids+=($!)

sudo ./monitor_pmap_script.sh dockerd &
pids+=($!)

sudo ./monitor_pmap_script.sh kube-apiserver &
pids+=($!)

sudo ./monitor_pmap_script.sh kube-controller &
pids+=($!)

sudo ./monitor_pmap_script.sh kubelet &
pids+=($!)

sudo ./monitor_pmap_script.sh kube-proxy &
pids+=($!)

sudo ./monitor_pmap_script.sh kube-scheduler &
pids+=($!)

sudo ./monitor_pmap_script.sh etcd &
pids+=($!)

sudo ./monitor_pmap_script.sh calico-node &
pids+=($!)

sudo ./monitor_pmap_script.sh containerd-shim &
pids+=($!)

sudo ./monitor_pmap_script.sh coredns &
pids+=($!)

sudo ./monitor_pmap_script.sh systemd &
pids+=($!)

sudo ./monitor_pmap_script.sh java &
pids+=($!)

sudo ./monitor_pmap_script.sh beam.smp &
pids+=($!)

sudo ./monitor_pmap_script.sh redis-server &
pids+=($!)

sudo ./monitor_pmap_script.sh snapd &
pids+=($!)

sudo ./monitor_pmap_script.sh bird  &
pids+=($!)

./start_systemtap.sh &
pids+=($!)

trap "echo 'Encerrando...'; sudo kill ${pids[*]}; exit" SIGINT SIGTERM
wait


