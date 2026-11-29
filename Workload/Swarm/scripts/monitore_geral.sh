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

#java
#unpigz
#systemd
#multipathd
#snapd
#containerd-shim
#sshd
#systemd-resolve
#systemd-journal
#packagekitd
#networkd-dispat
#udisksd
#beam.smp
#polkitd
#mysqld
#stap
#fwupd

sudo ./monitor_proc.sh java &
pids+=($!)
sudo ./monitor_proc.sh unpigz &
pids+=($!)
sudo ./monitor_proc.sh systemd &
pids+=($!)
sudo ./monitor_proc.sh multipathd &
pids+=($!)
sudo ./monitor_proc.sh snapd &
pids+=($!)
sudo ./monitor_proc.sh containerd-shim &
pids+=($!)
sudo ./monitor_proc.sh sshd &
pids+=($!)
sudo ./monitor_proc.sh systemd-resolve &
pids+=($!)
sudo ./monitor_proc.sh systemd-journal &
pids+=($!)
sudo ./monitor_proc.sh packagekitd &
pids+=($!)
sudo ./monitor_proc.sh networkd-dispat &
pids+=($!)
sudo ./monitor_proc.sh udisksd &
pids+=($!)
sudo ./monitor_proc.sh beam.smp &
pids+=($!)
sudo ./monitor_proc.sh polkitd &
pids+=($!)
sudo ./monitor_proc.sh mysqld &
pids+=($!)
sudo ./monitor_proc.sh stap &
pids+=($!)
sudo ./monitor_proc.sh fwupd &
pids+=($!)

sudo ./monitor_pmap_script.sh containerd &
pids+=($!)
sudo ./monitor_pmap_script.sh dockerd &
pids+=($!)
sudo ./monitor_pmap_script.sh java &
pids+=($!)
sudo ./monitor_pmap_script.sh unpigz &
pids+=($!)
sudo ./monitor_pmap_script.sh systemd &
pids+=($!)
sudo ./monitor_pmap_script.sh multipathd &
pids+=($!)
sudo ./monitor_pmap_script.sh snapd &
pids+=($!)
sudo ./monitor_pmap_script.sh containerd-shim &
pids+=($!)
sudo ./monitor_pmap_script.sh sshd &
pids+=($!)
sudo ./monitor_pmap_script.sh systemd-resolve &
pids+=($!)
sudo ./monitor_pmap_script.sh systemd-journal &
pids+=($!)
sudo ./monitor_pmap_script.sh packagekitd &
pids+=($!)
sudo ./monitor_pmap_script.sh networkd-dispat &
pids+=($!)
sudo ./monitor_pmap_script.sh udisksd &
pids+=($!)
sudo ./monitor_pmap_script.sh beam.smp &
pids+=($!)
sudo ./monitor_pmap_script.sh polkitd &
pids+=($!)
sudo ./monitor_pmap_script.sh mysqld &
pids+=($!)
sudo ./monitor_pmap_script.sh stap &
pids+=($!)
sudo ./monitor_pmap_script.sh fwupd &
pids+=($!)


./start_systemtap.sh &
pids+=($!)

trap "echo 'Encerrando...'; sudo kill ${pids[*]}; exit" SIGINT SIGTERM
wait


