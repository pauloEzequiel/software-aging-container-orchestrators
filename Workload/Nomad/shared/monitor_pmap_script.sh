#!/bin/bash

# Configuração do arquivo de log

PROC_NAME="$1"
   
   if [ -z "$PROC_NAME" ]; then
     exit 1
   fi
   
#LOG_DIR="/logs/mem_regions_${PROC_NAME}_$(uname -n)_logs"
LOG_DIR="/logs/mem_regions_${PROC_NAME}_$(uname -n)_logs"
#LOG_DIR_RAW="/logs/raw_pmap_${PROC_NAME}"  
mkdir -m 777 -p "$LOG_DIR"
#mkdir -m 777 -p "$LOG_DIR_RAW"

PID=$(pgrep -o -x "$PROC_NAME")

while true; do
  PID=$(pgrep -o -x "$PROC_NAME")
  #PID=$(pgrep -f "simulate_aging.py" | head -n 1)
  #PID=$(pgrep -f "simulate_aging.py")
  date_time=$(date +%d-%m-%Y-%H:%M:%S)

  if [ -n "$PID" ] && ps -p $PID > /dev/null 2>&1; then
    #RAW_LOG_FILE="$LOG_DIR_RAW/pmap_raw_${date_time}.log"
    sudo pmap -XX $PID | #tee "$RAW_LOG_FILE" | \
    awk -v dt="$date_time" -v logdir="$LOG_DIR" '
      /^[[:space:]]*[0-9a-f]/ {
      
        map=$NF
        gsub(/[\[\]]/,"",map)
       
        if ($NF ~ /^(rd|wr|ex|sh|mr|mw|me|ms|gd|pf|lo|io|sr|rr|dc|de|ac|nr|ht|sf|ar|wf|dd|sd|mm|hg|nh|mg|bt|mt|um|uw|ui|ss|sl|lf|dp|gu)$/) {
          map = "anon"
        }
       
        adress=$1
        inode=$5
        size=$6
        kpagesize=$7
        mmupagesize=$8
        rss=$9
        pss=$10
        shared_clean=$11
        shared_dirty=$12
        private_clean=$13
        private_dirty=$14
        referenced=$15
        anonymous=$16
        lazyfree=$17
        anonthp=$18
        shmem_pmd=$19
        file_pmd=$20
        shared_huge=$21
        private_huge=$22
        swap=$23
        swappss=$24
        locked=$25
        thpeligible=$26
        
        # Armazenar todas as flags de VmFlags (de $27 até $(NF-1), pois $NF é o mapping)
        vmflags=""
        for(i=27; i<=NF; i++) {
          vmflags = vmflags (i>27 ? " " : "") $i
        }

        safe_map=map
        gsub(/[^a-zA-Z0-9_.-]/,"_",safe_map)
        logfile=logdir "/" safe_map ".log"

        if ((getline line < logfile) < 0) {
          print "Data;Adress;Inode;Size;KernelPageSize;MMUPageSize;Rss;Pss;Shared_Clean;Shared_Dirty;Private_Clean;Private_Dirty;Referenced;Anonymous;LazyFree;AnonHugePages;ShmemPmdMapped;FilePmdMapped;Shared_Hugetlb;Private_Hugetlb;Swap;SwapPss;Locked;THPeligible;VmFlags;Mapping" > logfile
        }
        close(logfile)

        printf "%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s\n", \
               dt, adress, inode, size, kpagesize, mmupagesize, rss, pss, shared_clean, shared_dirty, private_clean, private_dirty, referenced, anonymous, lazyfree, anonthp, shmem_pmd, file_pmd, shared_huge, private_huge, swap, swappss, locked, thpeligible, vmflags, map >> logfile
      }
    '
  else
    echo "$date_time;NO_PID" >> "$LOG_DIR/no_pid.log"
  fi

  sleep 60
done


