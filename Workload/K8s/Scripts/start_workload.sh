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
    pkill -f "monitor_proc.sh kube-apiserver"
    pkill -f "monitor_proc.sh kube-controller"
    pkill -f "monitor_proc.sh kubelet"
    pkill -f "monitor_proc.sh kube-proxy"
    pkill -f "monitor_proc.sh kube-scheduler"
    pkill -f "monitor_proc.sh etcd"
    pkill -f "monitor_proc.sh calico-node"
    pkill -f "monitor_proc.sh containerd-shim"
    pkill -f "monitor_proc.sh coredns"
    pkill -f "monitor_proc.sh systemd"
    pkill -f "monitor_proc.sh java"
    pkill -f "monitor_proc.sh beam.smp"
    pkill -f "monitor_proc.sh redis-server"
    pkill -f "monitor_proc.sh snapd"
    pkill -f "monitor_proc.sh bird"
    pkill -f "monitor_pmap_script.sh containerd"
    pkill -f "monitor_pmap_script.sh dockerd"
    pkill -f "monitor_pmap_script.sh kube-apiserver"
    pkill -f "monitor_pmap_script.sh kube-controller"
    pkill -f "monitor_pmap_script.sh kubelet"
    pkill -f "monitor_pmap_script.sh kube-proxy"
    pkill -f "monitor_pmap_script.sh kube-scheduler"
    pkill -f "monitor_pmap_script.sh etcd"
    pkill -f "monitor_pmap_script.sh calico-node"
    pkill -f "monitor_pmap_script.sh containerd-shim"
    pkill -f "monitor_pmap_script.sh coredns"
    pkill -f "monitor_pmap_script.sh systemd"
    pkill -f "monitor_pmap_script.sh java"
    pkill -f "monitor_pmap_script.sh beam.smp"
    pkill -f "monitor_pmap_script.sh redis-server"
    pkill -f "monitor_pmap_script.sh snapd"
    pkill -f "monitor_pmap_script.sh bird "
    pkill -f "start_systemtap.sh"


    # Deleta os deployments
    echo "$(timestamp) Deletando deployments..."
    kubectl delete -f services_a.yaml 2>/dev/null || echo "$(date +'%Y-%m-%d %H:%M:%S') Falha ao deletar stack ngix"
    kubectl delete -f services_b.yaml 2>/dev/null || echo "$(date +'%Y-%m-%d %H:%M:%S') Falha ao deletar stack rabbitmq"
    kubectl delete -f services_c.yaml 2>/dev/null || echo "$(date +'%Y-%m-%d %H:%M:%S') Falha ao deletar stack redis"
    kubectl delete -f services_d.yaml 2>/dev/null || echo "$(date +'%Y-%m-%d %H:%M:%S') Falha ao deletar stack postegres"

    echo "$(timestamp) Limpeza concluída. Encerrando script."
    exit 0
}

# Configura a captura de Ctrl+C (SIGINT)
trap cleanup SIGINT


# docker network create --driver overlay teastore-net 2>/dev/null

# docker stack deploy -c teastory-stack.yaml teastore
# # Aguardando um tempo para que o teastore realmente inicialize
# sleep 300s

# echo "$(timestamp) O TeaStore foi iniciado"
echo "$(timestamp) Iniciando o Script de monitoramento"

# Lista de scripts de monitoramento
scripts=(
     cpu_script.sh
    disco_script.sh
    memoria_script.sh
    "monitor_proc.sh containerd"
    "monitor_proc.sh dockerd"
    "monitor_proc.sh kube-apiserver"
    "monitor_proc.sh kube-controller"
    "monitor_proc.sh kubelet"
    "monitor_proc.sh kube-proxy"
    "monitor_proc.sh kube-scheduler"
    "monitor_proc.sh etcd"
    "monitor_proc.sh calico-node"
    "monitor_proc.sh containerd-shim"
    "monitor_proc.sh coredns"
    "monitor_proc.sh systemd"
    "monitor_proc.sh java"
    "monitor_proc.sh beam.smp"
    "monitor_proc.sh redis-server"
    "monitor_proc.sh snapd"
    "monitor_proc.sh bird"
    "monitor_pmap_script.sh containerd"
    "monitor_pmap_script.sh dockerd"
    "monitor_pmap_script.sh kube-apiserver"
    "monitor_pmap_script.sh kube-controller"
    "monitor_pmap_script.sh kubelet"
    "monitor_pmap_script.sh kube-proxy"
    "monitor_pmap_script.sh kube-scheduler"
    "monitor_pmap_script.sh etcd"
    "monitor_pmap_script.sh calico-node"
    "monitor_pmap_script.sh containerd-shim"
    "monitor_pmap_script.sh coredns"
    "monitor_pmap_script.sh systemd"
    "monitor_pmap_script.sh java"
    "monitor_pmap_script.sh beam.smp"
    "monitor_pmap_script.sh redis-server"
    "monitor_pmap_script.sh snapd"
    "monitor_pmap_script.sh bird"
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
kubectl get nodes --kubeconfig /home/vagrant/.kube/config -o wide


# Exibe contagem de pods
servico_funcionando=$(kubectl get pods --kubeconfig /home/vagrant/.kube/config --all-namespaces | grep -c Running)
servico_pendente=$(kubectl get pods --kubeconfig /home/vagrant/.kube/config --all-namespaces | grep -c Pending)
echo $(timestamp) "services em funcionamento : $servico_funcionando "
echo $(timestamp) "services  pendentes: $servico_pendente"
echo "$(timestamp);$servico_funcionando;$servico_pendente" >> "$LOG_FILE"


# Funcao para exibir status dos nodes
get_nodes_status() {
    echo "$(timestamp) Status dos nodes"
    kubectl get nodes --kubeconfig /home/vagrant/.kube/config -o wide
}

# Funcao para exibir contagem de pods em funcionamento e pendentes
get_pods_count() {
    servico_funcionando=$(kubectl get pods --kubeconfig /home/vagrant/.kube/config --all-namespaces | grep -c Running)
    servico_pendente=$(kubectl get pods --kubeconfig /home/vagrant/.kube/config --all-namespaces | grep -c Pending)
    echo $(timestamp) "services em funcionamento : $servico_funcionando "
    echo $(timestamp) "services  pendentes: $servico_pendente"
}

log_pod_status() {
    servico_funcionando=$(kubectl get pods --kubeconfig /home/vagrant/.kube/config --all-namespaces | grep -c Running)
    servico_pendente=$(kubectl get pods --kubeconfig /home/vagrant/.kube/config --all-namespaces | grep -c Pending)
    echo $(timestamp) "services em funcionamento : $servico_funcionando "
    echo $(timestamp) "services  pendentes: $servico_pendente"
    echo "$(timestamp);$servico_funcionando;$servico_pendente" >> "$LOG_FILE"
}

# Funcao para iniciar os pods
start_pods() {
   local replicas=$1
   local service_file=$2
   local service_name=$3

   echo "$(timestamp) Iniciando ${replicas} instâncias no Kubernates (${service_name})..."
   # Submete/atualiza o job
   export REPLICAS=$replicas
   envsubst < "${service_file}" | kubectl  apply --kubeconfig /home/vagrant/.kube/config -f -
}

# Funcao para deletar os pods
delete_pods() {
  local service_name=$1

  echo "$(timestamp) Deletando Servico '${service_name}'..."
  # -detach garante que o comando retorne imediatamente após a solicitação
  kubectl delete --kubeconfig /home/vagrant/.kube/config -f "${service_name}" 2>/dev/null \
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
            sleep $((RANDOM % 181 + 60 ))
            log_pod_status
            delete_pods "$file"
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

