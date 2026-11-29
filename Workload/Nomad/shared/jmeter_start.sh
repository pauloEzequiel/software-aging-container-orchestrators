#!/bin/bash

# ================================
# Instalação Global do Apache JMeter
# Versão: 5.6.3
# Local: /opt/apache-jmeter-5.6.3
# ================================

/home/vagrant/apache-jmeter-5.6.3/bin/jmeter -t teastore_browse_nogui.jmx -Jhostname=192.168.57.10 -Jport=30880 -JnumUser=50 -JrampUp=60 -Jusername=user2 -Jpassword=password -Jfilename=../jmeter_workload.csv -n

$INSTALL_DIR/$JMETER_FOLDER/bin/jmeter -n -t /shared/scripts/teastore_browse_nogui.jmx \
  -Jhostname=192.168.56.10 \
  -Jport=8080 \
  -JnumUser=50 \
  -JrampUp=120\
  -Jusername=user2 \
  -Jpassword=password \
  -Jfilename=/logs/jmeter_workload.csv \
  -j /logs/jmeter_execucao.log
