   #!/bin/bash
   
   PROC_NAME="$1"
   
   if [ -z "$PROC_NAME" ]; then
     exit 1
   fi
   
   #LOG_FILE="/logs/monitor_$(uname -n)_${PROC_NAME}.log"
   LOG_FILE="/shared/monitor_$(uname -n)_${PROC_NAME}.log"
   
   echo "date_time; system; cpu; mem; vmrss; vsz; thread; swap; kB_rd_s; kB_wr_s; kB_ccwr_s; iodelay">>$LOG_FILE
   
   while true; do
     #pidHead=$(pidof -s "$PROC_NAME")
     pidHead=$(pgrep -o -x "$PROC_NAME")
     #pidHead=$(pgrep -f "simulate_aging.py" | head -n 1)
     date_time=$(date +%d-%m-%Y-%H:%M:%S)
   
     if [ -n "$pidHead" ]; then
       dados=$(pidstat -u -h -p "$pidHead" -T ALL -r 1 1 | sed -n '4p')
       thread=$(grep -E '^Threads:' /proc/"$pidHead"/status | awk '{print $2}')
       system=$(echo "$dados" | awk '{print $6}')
       cpu=$(echo "$dados" | awk '{print $9}')
       mem=$(echo "$dados" | awk '{print $15}')
       vmrss=$(echo "$dados" | awk '{print $14}')
       vsz=$(echo "$dados" | awk '{print $13}')
       swap=$(grep -E '^VmSwap:' /proc/"$pidHead"/status | awk '{print $2}')
   
       dados2=$(pidstat -d -h -p "$pidHead" -u 1 3 | sed -n '4p')
       kB_rd_s=$(echo "$dados2" | awk '{print $11}')
       kB_wr_s=$(echo "$dados2" | awk '{print $12}')
       kB_ccwr_s=$(echo "$dados2" | awk '{print $13}')
       iodelay=$(echo "$dados2" | awk '{print $14}')
   
       echo "$date_time;  $system;  $cpu;  $mem;  $vmrss;  $vsz;  $thread;  $swap; $kB_rd_s; $kB_wr_s; $kB_ccwr_s;  $iodelay">>$LOG_FILE
     else
       echo "$date_time; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0">>$LOG_FILE
     fi
     sleep 60
   done