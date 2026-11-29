#!/bin/bash

# Funcao para formatar o timestamp
timestamp() {
    date +"%Y-%m-%d %H:%M:%S"
}
# Funcao para limpar processos e Kubernetes ao receber Ctrl+C
cleanup() {
    echo "$(timestamp) Recebido Ctrl+C, iniciando limpeza..."

    # Para todos os scripts de monitoramento em background
    
    echo "$(timestamp) Encerrando scripts de monitoramento..."
    pkill -f "cpu_script.sh"
    pkill -f "disco_script.sh"
    pkill -f "memoria_script.sh"
    pkill -f "monitor_proc.sh containerd"
    pkill -f "monitor_proc.sh dockerd"
    pkill -f "monitor_proc.sh consul"
    pkill -f "monitor_proc.sh nomad"


    # Para o Kubernetes
    echo "$(timestamp) Parando o Kubernetes..."
    sudo systemctl stop kubelet || echo "$(timestamp) Falha ao parar o kubelet"

    # Deleta todos os pods
    echo "$(timestamp) Deletando todos os pods..."
    kubectl delete pods --all --grace-period=0 --force 2>/dev/null || echo "$(timestamp) Nenhum pod para deletar"

    # Deleta os deployments
    echo "$(timestamp) Deletando deployments..."
     nomad job stop -purge -detach services_a 2>/dev/null || echo "$(date +'%Y-%m-%d %H:%M:%S') Falha ao deletar stack 150services_a"
     nomad job stop -purge -detach services_b 2>/dev/null || echo "$(date +'%Y-%m-%d %H:%M:%S') Falha ao deletar stack 150services_b"
     nomad job stop -purge -detach services_c 2>/dev/null || echo "$(date +'%Y-%m-%d %H:%M:%S') Falha ao deletar stack 150services_c"
	 nomad job stop -purge -detach services_d 2>/dev/null || echo "$(date +'%Y-%m-%d %H:%M:%S') Falha ao deletar stack 150services_c"

    echo "$(timestamp) Limpeza concluída. Encerrando script."
    exit 0
}

# Configura a captura de Ctrl+C (SIGINT)
trap cleanup SIGINT

Iniciando teastore
nomad job run -detach teastore.hcl
sleep 60s

echo "$(timestamp) Iniciando o Script de monitoramento"

# Lista de scripts de monitoramento
scripts=(
    cpu_script.sh
    disco_script.sh
    memoria_script.sh
    "monitor_proc.sh containerd"
    "monitor_proc.sh dockerd"
    "monitor_proc.sh consul" 
    "monitor_proc.sh nomad"
    "monitor_proc.sh java"
    "monitor_proc.sh docker-proxy"
    "monitor_proc.sh docker"
    "monitor_proc.sh mysqld"
    "monitor_proc.sh containerd-shim"
    "monitor_proc.sh netns"
    "monitor_proc.sh cron"
    "monitor_proc.sh beam.smp"
    "monitor_proc.sh postgres"
    "monitor_proc.sh systemd"
    "monitor_proc.sh erl_child_setup"
    "monitor_proc.sh multipathd"
    "monitor_proc.sh redis-server"
    "monitor_pmap_script.sh containerd"
    "monitor_pmap_script.sh dockerd"
    "monitor_pmap_script.sh consul" 
    "monitor_pmap_script.sh nomad"
    "monitor_pmap_script.sh java"
    "monitor_pmap_script.sh docker-proxy"
    "monitor_pmap_script.sh docker"
    "monitor_pmap_script.sh mysqld"
    "monitor_pmap_script.sh containerd-shim"
    "monitor_pmap_script.sh netns"
    "monitor_pmap_script.sh cron"
    "monitor_pmap_script.sh beam.smp"
    "monitor_pmap_script.sh postgres"
    "monitor_pmap_script.sh systemd"
    "monitor_pmap_script.sh erl_child_setup"
    "monitor_pmap_script.sh multipathd"
    "monitor_pmap_script.sh redis-server"
    start_systemtap.sh
)

# Executa scripts de monitoramento em background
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

LOG_FILE="/shared/servicos.log"

# Cabeçalho do log (executa apenas uma vez se o arquivo não existir)
if [ ! -f "$LOG_FILE" ]; then
    echo "data;servicos_funcionando;servicos_pendentes" >> "$LOG_FILE"
fi

sleep 20s

# Exibe status dos nodes
echo $(timestamp) "status dos nodes"
nomad node status -verbose


# Exibe contagem de pods
servico_funcionando=$(nomad alloc status -json | jq '[.[] | select(.ClientStatus == "running")] | length' )
servico_pendente=$(nomad alloc status -json | jq '[.[] | select(.ClientStatus == "pending")] | length')
echo $(timestamp) "services em funcionamento : $servico_funcionando "
echo $(timestamp) "services  pendentes: $servico_pendente"
echo "$(timestamp);$servico_funcionando;$servico_pendente" >> "$LOG_FILE"


# echo $(timestamp) "12 horas de monitoramento sem stressload"

# sleep 43200s

# echo $(timestamp) "Concluído 12 horas de monitoramento sem stressload"

# Exibe status dos nodes
echo $(timestamp) "status dos nodes"
nomad node status -verbose


# Exibe contagem de pods
servico_funcionando=$(nomad alloc status -json | jq '[.[] | select(.ClientStatus == "running")] | length' )
servico_pendente=$(nomad alloc status -json | jq '[.[] | select(.ClientStatus == "pending")] | length')
echo $(timestamp) "services em funcionamento : $servico_funcionando "
echo $(timestamp) "services  pendentes: $servico_pendente"
echo "$(timestamp);$servico_funcionando;$servico_pendente" >> "$LOG_FILE"


# Funcao para exibir status dos nodes
get_nodes_status() {
    echo "$(timestamp) Status dos nodes"
    nomad node status -verbose
}

# Funcao para exibir contagem de pods em funcionamento e pendentes
get_pods_count() {
    servico_funcionando=$(nomad alloc status -json | jq '[.[] | select(.ClientStatus == "running")] | length' )
    servico_pendente=$(nomad alloc status -json | jq '[.[] | select(.ClientStatus == "pending")] | length')
    echo $(timestamp) "services em funcionamento : $servico_funcionando "
    echo $(timestamp) "services  pendentes: $servico_pendente"
}

log_pod_status() {
    servico_funcionando=$(nomad alloc status -json | jq '[.[] | select(.ClientStatus == "running")] | length' )
    servico_pendente=$(nomad alloc status -json | jq '[.[] | select(.ClientStatus == "pending")] | length')
    echo $(timestamp) "services em funcionamento : $servico_funcionando "
    echo $(timestamp) "services  pendentes: $servico_pendente"
    echo "$(timestamp);$servico_funcionando;$servico_pendente" >> "$LOG_FILE"
}

# Funcao para iniciar os pods
start_pods() {
   local replicas=$1
   local job_file=$2
   local job_name=$3
   echo "$(timestamp) Iniciando ${replicas} instâncias no Nomad (${job_name})..."
   
   # Submete/atualiza o job
   nomad job run -detach -var="replicas=${replicas}" "${job_file}"
}

# Funcao para deletar os pods
delete_pods() {
  local job_name=$1

  echo "$(timestamp) Deletando job '${job_name}'..."
  nomad job stop -purge "${job_name}" 2>/dev/null \
    || echo "$(timestamp) Falha ao deletar job '${job_name}'"
}


# Funcao  de criacao e remocao dos pods
create_and_remove_pods() {
    # Localizando variáveis para evitar poluição global
    local max_life_cycles=$((RANDOM % 4 + 1))
    local index job file replicas pids=()

    echo "$(timestamp) Subindo $max_life_cycles serviços paralelos"

    declare -a jobs=("services_nginx" "services_rabbitmq" "services_redis" "services_postgres")
    declare -a files=("/shared/scripts/services_a.hcl" \
                      "/shared/scripts/services_b.hcl" \
                      "/shared/scripts/services_c.hcl" \
                      "/shared/scripts/services_d.hcl")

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



