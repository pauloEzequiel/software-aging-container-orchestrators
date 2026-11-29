#!/bin/bash
mkdir -p ./coleta_total_logs
vagrant ssh-config > ssh_config

for node in manager worker1 worker2 worker3 client-jmeter; do
    echo "Coletando logs de $node..."
    # Cria pasta local para o nó
    mkdir -p ./coleta_total_logs/$node
    # Baixa tudo da partição de logs
    scp -F ssh_config -r $node:/logs/* ./coleta_total_logs/$node/
done
echo "Concluído!"
