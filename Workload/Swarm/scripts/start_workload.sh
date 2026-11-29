#!/bin/bash

# Funcao para formatar o timestamp
timestamp() {
    date +"%Y-%m-%d %H:%M:%S"
}
# Funcao para limpar processos ao receber Ctrl+C
cleanup() {
    echo "$(timestamp) Recebido Ctrl+C, iniciando limpeza..."

    # Para todos os scripts de monitoramento em background
    
    echo "$(timestamp) Encerrando scripts de monitoramento..."
    pkill -f "cpu_script.sh"
    pkill -f "disco_script.sh"
    pkill -f "memoria_script.sh"
    pkill -f "monitor_proc.sh containerd"
    pkill -f "monitor_proc.sh dockerd"
    pkill -f "monitor_proc.sh java"
    pkill -f "monitor_proc.sh unpigz"
    pkill -f "monitor_proc.sh systemd"
    pkill -f "monitor_proc.sh multipathd"
    pkill -f "monitor_proc.sh snapd"
    pkill -f "monitor_proc.sh containerd-shim"
    pkill -f "monitor_proc.sh sshd"
    pkill -f "monitor_proc.sh systemd-resolve"
    pkill -f "monitor_proc.sh systemd-journal"
    pkill -f "monitor_proc.sh packagekitd"
    pkill -f "monitor_proc.sh networkd-dispat"
    pkill -f "monitor_proc.sh udisksd"
    pkill -f "monitor_proc.sh beam.smp"
    pkill -f "monitor_proc.sh polkitd"
    pkill -f "monitor_proc.sh mysqld"
    pkill -f "monitor_proc.sh stap"
    pkill -f "monitor_proc.sh fwupd"

    pkill -f "monitor_pmap_script.sh containerd"
    pkill -f "monitor_pmap_script.sh dockerd"
    pkill -f "monitor_pmap_script.sh java"
    pkill -f "monitor_pmap_script.sh unpigz"
    pkill -f "monitor_pmap_script.sh systemd"
    pkill -f "monitor_pmap_script.sh multipathd"
    pkill -f "monitor_pmap_script.sh snapd"
    pkill -f "monitor_pmap_script.sh containerd-shim"
    pkill -f "monitor_pmap_script.sh sshd"
    pkill -f "monitor_pmap_script.sh systemd-resolve"
    pkill -f "monitor_pmap_script.sh systemd-journal"
    pkill -f "monitor_pmap_script.sh packagekitd"
    pkill -f "monitor_pmap_script.sh networkd-dispat"
    pkill -f "monitor_pmap_script.sh udisksd"
    pkill -f "monitor_pmap_script.sh beam.smp"
    pkill -f "monitor_pmap_script.sh polkitd"
    pkill -f "monitor_pmap_script.sh mysqld"
    pkill -f "monitor_pmap_script.sh stap"
    pkill -f "monitor_pmap_script.sh fwupd"
    pkill -f "start_systemtap.sh"


    # Deleta os deployments
    echo "$(timestamp) Deletando deployments..."
    docker stack rm services_a 2>/dev/null || echo "$(date +'%Y-%m-%d %H:%M:%S') Falha ao deletar stack services_a"
    docker stack rm services_b 2>/dev/null || echo "$(date +'%Y-%m-%d %H:%M:%S') Falha ao deletar stack services_b"
    docker stack rm services_c 2>/dev/null || echo "$(date +'%Y-%m-%d %H:%M:%S') Falha ao deletar stack services_c"
    docker stack rm services_d 2>/dev/null || echo "$(date +'%Y-%m-%d %H:%M:%S') Falha ao deletar stack services_d"
     
    echo "$(timestamp) Limpeza concluída. Encerrando script."
    exit 0
}

# Configura a captura de Ctrl+C (SIGINT)
trap cleanup SIGINT


docker network create --driver overlay teastore-net 2>/dev/null

docker stack deploy -c teastory-stack.yaml teastore
# # Aguardando um tempo para que o teastore realmente inicialize
sleep 300s

# echo "$(timestamp) O TeaStore foi iniciado"
echo "$(timestamp) Iniciando o Script de monitoramento"

# Lista de scripts de monitoramento
scripts=(
    cpu_script.sh
    disco_script.sh
    memoria_script.sh
    "monitor_proc.sh containerd"
    "monitor_proc.sh dockerd"
    "monitor_proc.sh java"
    "monitor_proc.sh unpigz"
    "monitor_proc.sh systemd"
    "monitor_proc.sh multipathd"
    "monitor_proc.sh snapd"
    "monitor_proc.sh containerd-shim"
    "monitor_proc.sh sshd"
    "monitor_proc.sh systemd-resolve"
    "monitor_proc.sh systemd-journal"
    "monitor_proc.sh packagekitd"
    "monitor_proc.sh networkd-dispat"
    "monitor_proc.sh udisksd"
    "monitor_proc.sh beam.smp"
    "monitor_proc.sh polkitd"
    "monitor_proc.sh mysqld"
    "monitor_proc.sh stap"
    "monitor_proc.sh fwupd"
    "monitor_pmap_script.sh containerd"
    "monitor_pmap_script.sh dockerd"
    "monitor_pmap_script.sh java"
    "monitor_pmap_script.sh unpigz"
    "monitor_pmap_script.sh systemd"
    "monitor_pmap_script.sh multipathd"
    "monitor_pmap_script.sh snapd"
    "monitor_pmap_script.sh containerd-shim"
    "monitor_pmap_script.sh sshd"
    "monitor_pmap_script.sh systemd-resolve"
    "monitor_pmap_script.sh systemd-journal"
    "monitor_pmap_script.sh packagekitd"
    "monitor_pmap_script.sh networkd-dispat"
    "monitor_pmap_script.sh udisksd"
    "monitor_pmap_script.sh beam.smp"
    "monitor_pmap_script.sh polkitd"
    "monitor_pmap_script.sh mysqld"
    "monitor_pmap_script.sh stap"
    "monitor_pmap_script.sh fwupd"
    start_systemtap.sh
)

for item in "${scripts[@]}"; do
    # Extrai apenas o primeiro nome para verificar se o arquivo existe
    script_file=$(echo $item | awk '{print $1}')
    
    if [[ -f "$script_file" ]]; then
        echo "$(timestamp) Iniciando $item..."
        # Executa o item sem aspas para que os argumentos sejam passados
        sudo ./$item &
    else
        echo "$(timestamp) Erro: $script_file não encontrado"
    fi
done

echo "$(timestamp) Todos os scripts de monitoramento foram iniciados"

LOG_FILE="/logs/servicos.log"

# Cabeçalho do log (executa apenas uma vez se o arquivo não existir)
if [ ! -f "$LOG_FILE" ]; then
    echo "data;servicos_funcionando;servicos_pendentes" >> "$LOG_FILE"
fi

sleep 20s

# Exibe status dos nodes
echo $(timestamp) "status dos nodes"
docker node ls


# Exibe contagem de pods
servico_funcionando=$(docker service ls | awk 'NR>1 {split($4,a,"/"); total+=a[1]} END {print total}')
servico_pendente=$(docker service ls | awk 'NR>1 {split($4,a,"/"); faltando += (a[2]-a[1])} END {print faltando}')
echo $(timestamp) "services em funcionamento : $servico_funcionando "
echo $(timestamp) "services  pendentes: $servico_pendente"
echo "$(timestamp);$servico_funcionando;$servico_pendente" >> "$LOG_FILE"


# Funcao para exibir status dos nodes
get_nodes_status() {
    echo "$(timestamp) Status dos nodes"
    docker node ls
}

# Funcao para exibir contagem de pods em funcionamento e pendentes
get_pods_count() {
    servico_funcionando=$(docker service ls | awk 'NR>1 {split($4,a,"/"); total+=a[1]} END {print total}')
    servico_pendente=$(docker service ls | awk 'NR>1 {split($4,a,"/"); faltando += (a[2]-a[1])} END {print faltando}')
    echo $(timestamp) "services em funcionamento : $servico_funcionando "
    echo $(timestamp) "services  pendentes: $servico_pendente"
}

log_pod_status() {
    servico_funcionando=$(docker service ls | awk 'NR>1 {split($4,a,"/"); total+=a[1]} END {print total}')
    servico_pendente=$(docker service ls | awk 'NR>1 {split($4,a,"/"); faltando += (a[2]-a[1])} END {print faltando}')
    echo $(timestamp) "services em funcionamento : $servico_funcionando "
    echo $(timestamp) "services  pendentes: $servico_pendente"
    echo "$(timestamp);$servico_funcionando;$servico_pendente" >> "$LOG_FILE"
}

# Funcao para iniciar os pods
start_pods() {
   local replicas=$1
   local service_file=$2
   local service_name=$3

   echo "$(timestamp) Iniciando ${replicas} instâncias no Swarm (${service_file})..."
   # Submete/atualiza o job
   REPLICAS=$replicas docker stack deploy -c "${service_file}" "${service_name}"
}

# Funcao para deletar os pods
delete_pods() {
  local service_name=$1

  echo "$(timestamp) Deletando Servico '${job_name}'..."
  # -detach garante que o comando retorne imediatamente após a solicitação
  docker stack rm "${service_name}" 2>/dev/null \
    || echo "$(timestamp) Falha ao enviar comando de parada para '${service_name}'"
}

# Funcao  de criacao e remocao dos pods
create_and_remove_pods() {
    # Localizando variáveis para evitar poluição global
    local max_life_cycles=$((RANDOM % 4 + 1))
    local index job file replicas pids=()

    echo "$(timestamp) Subindo $max_life_cycles serviços paralelos"

    declare -a jobs=("services_nginx" "services_rabbitmq" "services_redis" "services_postgres")
    declare -a files=("/shared/scripts/service_a.yaml" \
                      "/shared/scripts/service_b.yaml" \
                      "/shared/scripts/service_c.yaml" \
                      "/shared/scripts/service_d.yaml")

    for ((i=0; i<max_life_cycles; i++)); do
        index=$((RANDOM % 4))
        job="${jobs[$index]}"
        file="${files[$index]}"
        replicas=$((RANDOM % 150 + 1))

        echo "$(timestamp) Subindo $job com $replicas replicas"

        # Bloco em background
        {
            start_pods "$replicas" "$file" "$job"
            sleep $((RANDOM % 180 + 60))
            log_pod_status
            delete_pods "$job"
        } &

        pids+=($!)
    done

    # Espera ativa pelos PIDs coletados
    for pid in "${pids[@]}"; do
        wait "$pid"
    done

    echo "$(timestamp) Todos os $max_life_cycles serviços finalizaram"
}


# Inicia o script principal
for iteracao in {1..4}; do
    echo "$(timestamp) >>> Interacao #${iteracao} de 4"

    echo $(timestamp) "12 horas de monitoramento sem carga de estresse"

    sleep 43200s
    
    echo $(timestamp) "Concluído 12 horas de monitoramento sem carga de estresse"
    
    get_nodes_status
    log_pod_status
    
    echo $(timestamp) "Iniciando loop de criação e remoção dos pods"
    echo $(timestamp) "Iniciando aproximadamente 3 dias de carga"
    
    
    inicio=$(date +%s)
    limite=$((3 * 24 * 60 * 60)) # 3 dias em segundos
    # Loop principal
    while true; do
        get_nodes_status
        get_pods_count
    
        echo "$(timestamp) Iniciando loop de criacao e remocao dos pods"
        create_and_remove_pods
    
        agora=$(date +%s)
        decorrido=$((agora - inicio))
    
        # Verifica se passou o limite de 3 dias
        if (( decorrido >= limite )); then
            echo "$(timestamp) Tempo limite de 3 dias atingido. Encerrando loop."
            break
        fi
    done

done


echo $(timestamp) "12 horas de monitoramento sem carga de estresse"

sleep 43200s

echo $(timestamp) "Concluído 12 horas de monitoramento sem carga de estresse"

get_nodes_status
log_pod_status

# Finaliza o script
echo "$(timestamp) Script concluido com sucesso"

