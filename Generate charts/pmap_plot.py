import pandas as pd
import matplotlib.pyplot as plt
import os
from sklearn.linear_model import TheilSenRegressor
from pymannkendall import original_test

# Configuração global de intervalos
intervals = [
    (0, 12, "green", 0.3),
    (84, 96, "green", 0.3),
    (168, 180, "green", 0.3),
    (252, 264, "green", 0.3),
    (336, 348, "green", 0.3)
]


def gerar_graficos_individuais_pmap(caminho_arquivo, output_dir, limite_horas=348):
    """
    Gera gráficos individuais para cada métrica de pmap.
    Cada métrica gera um arquivo SVG e PNG separado.
    """
    try:
        
        nome_arquivo = os.path.basename(caminho_arquivo)
        print(f"Processando: {nome_arquivo}...")

        # 1. Carregar e Limpar Colunas
        df = pd.read_csv(caminho_arquivo, sep=';', skipinitialspace=True, on_bad_lines='skip')
        df.columns = df.columns.str.strip()
        try:
            df = df[df['date_time'].str.strip() != 'date_time']
        except Exception as e:
            print(f"Aviso: Coluna 'date_time' não encontrada em {nome_arquivo}. Continuando sem filtragem.")
        # Remover Inode, VmFlags e Mapping conforme solicitado
        colunas_remover = ['Inode', 'VmFlags', 'Mapping']
        df = df.drop(columns=[c for c in colunas_remover if c in df.columns])

        # 2. Processar Tempo
        df['Data'] = pd.to_datetime(df['Data'], format='%d-%m-%Y-%H:%M:%S', errors='coerce')
        df = df.dropna(subset=['Data'])

        # Agrupar por data (somando as regiões de memória) e ordenar
        df_total = df.groupby('Data').sum(numeric_only=True).reset_index()
        df_total = df_total.sort_values('Data')

        if df_total.empty:
            print(f"Aviso: Nenhum dado válido encontrado em {nome_arquivo}.")
            return

        # Calcular horas decorridas
        tempo_inicio = df_total['Data'].iloc[0]
        df_total['horas'] = (df_total['Data'] - tempo_inicio).dt.total_seconds() / 3600

        # Filtro de limite de horas
        df_total = df_total[df_total['horas'] <= limite_horas]

        # 3. Preparar colunas para plotar
        colunas_plot = [c for c in df_total.columns if c not in ['Data', 'horas']]

        if len(colunas_plot) == 0:
            print(f"Aviso: Nenhuma métrica numérica para plotar em {nome_arquivo}.")
            return

        # Criar diretório de saída
        os.makedirs(output_dir, exist_ok=True)

        print(f"Gerando {len(colunas_plot)} gráficos individuais...")

        name = nome_arquivo.replace(".log", "")
        processo = os.path.basename(os.path.dirname(caminho_arquivo))
        
        X_completo = df_total['horas'].values.reshape(-1, 1)

        # 4. Loop para gerar cada gráfico individualmente
        for coluna in colunas_plot:
            
            # Criar figura individual
            fig, ax = plt.subplots(figsize=(10, 6))
            #fig.suptitle(f'Pmap {processo} - {name} - {coluna}', fontsize=16, fontweight='bold')

            # Conversão para MB (Eixo Y)
            valores_mb = df_total[coluna] / 1024

            ax.plot(df_total['horas'], valores_mb, color='tab:blue', linewidth=4)
            
            # Desenha os intervalos (faixas verdes)
            for interval in intervals:
                start, end, color, alpha = interval
                ax.axvspan(start, end, color=color, alpha=alpha)
            
            mask = ~valores_mb.isna()
            X_valido = X_completo[mask]
            Y_valido = valores_mb[mask].values

            # Calcula Regressão e Mann-Kendall apenas se houver dados suficientes
            if len(X_valido) > 1:
                # Regressão Theil-Sen
                modelo = TheilSenRegressor(random_state=42)
                modelo.fit(X_valido, Y_valido)
                Y_pred = modelo.predict(X_valido)
                ax.plot(X_valido, Y_pred, color='red', linewidth=2, linestyle='--', label='Trend (Theil-Sen)')

                # Estatística Mann-Kendall
                test_result = original_test(Y_valido)
                trend_text = (
                    f"Trend: {test_result.trend}\n"
                    f"p-value: {test_result.p:.4f}\n"
                    f"z-score: {test_result.z:.4f}"
                )

                # Caixa de texto com as estatísticas
                ax.text(
                    0.29, 0.89, trend_text,
                    transform=ax.transAxes,
                    fontsize=13,
                    verticalalignment='top',
                    horizontalalignment='right',
                    bbox=dict(boxstyle="round", alpha=0.8, facecolor='white', edgecolor='grey')
                )

            # Legenda e Estilização
            ax.legend(loc='best', fontsize=13)
            ax.set_ylabel('Megabytes (MB)', fontsize=13, fontweight='bold')
            ax.set_xlabel('Time (hours)', fontsize=13, fontweight='bold')
            ax.tick_params(axis='both', labelsize=13)
            ax.grid(True, linestyle='--', alpha=0.6)
            
            # Formata o eixo Y com 2 casas decimais
            ax.yaxis.set_major_formatter(plt.FuncFormatter(lambda x, p: f'{x:.2f}'))

            # Opcional: Definir limites dos eixos (descomente se quiser)
            ax.set_xlim(-5, 350)  # Define limites do eixo X (horas)
            # ax.set_ylim(0, 1000)  # Define limites do eixo Y (MB)

            # Ajusta o espaçamento
            plt.tight_layout()

            # Salva o gráfico em SVG e PNG
            nome_arquivo_svg = os.path.join(output_dir, f'{coluna}.pdf')
            #nome_arquivo_png = os.path.join(output_dir, f'{coluna}.png')
            plt.savefig(nome_arquivo_svg, format='pdf', bbox_inches='tight', dpi=300)
            #plt.savefig(nome_arquivo_png, format='png', bbox_inches='tight', dpi=150)
            
            plt.close(fig)
            print(f"  ✓ {coluna} - Salvo em SVG")

        print(f"\nTodos os gráficos foram salvos em: {output_dir}\n")

    except Exception as e:
        print(f"Erro ao processar {caminho_arquivo}: {e}")


def CriarGraficosIndividuaisPmap(_base_input,sufix_folder ,output_dir, folders):
   
    for folder in folders:
            # Extrair nome curto para a pasta de saída (removendo prefixos/sufixos)
            short_name = folder.replace("mem_regions_", "")
    
            if os.path.exists(f"{_base_input}/{folder}_{sufix_folder}"):
                for arquivo in os.listdir(f"{_base_input}/{folder}_{sufix_folder}"):
                     #if arquivo.endswith(".log"): # Garante que vai ler apenas arquivos de log
                     if arquivo=='anon.log' or arquivo=='sd.log': # Garante que vai ler apenas arquivos de log
                        caminho_completo = os.path.join(f"{_base_input}/{folder}_{sufix_folder}", arquivo)
                        gerar_graficos_individuais_pmap(caminho_completo, f"{output_dir}/{short_name}/{arquivo}")


# ==========================================
# EXECUÇÃO (padrão semelhante aos scripts de memória/cpu)
# ==========================================
if __name__ == '__main__':
    #arquivo_log = 'C:\\Users\\paulo\\OneDrive\\Documentos\\experimentos\\aging-experiment\\shared\\Resultados-sem-aging\\mem_regions_simulate_aging_manager_logs\\simulate_aging.log'
  

    folders_swarm =[
        "mem_regions_beam.smp",
        "mem_regions_containerd-shim",
        "mem_regions_containerd",
        "mem_regions_dockerd",
        "mem_regions_fwupd",
        "mem_regions_java",
        "mem_regions_multipathd",
        "mem_regions_mysqld",
        "mem_regions_networkd-dispat",
        "mem_regions_packagekitd",
        "mem_regions_polkitd",
        "mem_regions_snapd",
        "mem_regions_sshd",
        "mem_regions_stap",
        "mem_regions_systemd-journal",
        "mem_regions_systemd-resolve",
        "mem_regions_systemd",
        "mem_regions_udisksd",
        "mem_regions_unpigz"

    ]

    folders_kubernates =[
           "mem_regions_beam.smp", 
           "mem_regions_bird", 
           "mem_regions_calico-node", 
           "mem_regions_containerd", 
           "mem_regions_containerd-shim",
           "mem_regions_coredns", 
           "mem_regions_dockerd", 
           "mem_regions_etcd", 
           "mem_regions_java", 
           "mem_regions_kube-apiserver", 
           "mem_regions_kube-controller",
           "mem_regions_kubelet", 
           "mem_regions_kube-proxy", 
           "mem_regions_kube-scheduler", 
           "mem_regions_redis-server", 
           "mem_regions_snapd", 
           "mem_regions_systemd"

       ]


    folders_nomad =[
            "mem_regions_systemd",
            "mem_regions_redis-server",
            "mem_regions_postgres",
            "mem_regions_nomad",
            "mem_regions_netns",
            "mem_regions_mysqld",
            "mem_regions_multipathd",
            "mem_regions_java",
            "mem_regions_erl_child_setup",
            "mem_regions_docker-proxy",
            "mem_regions_docker",
            "mem_regions_dockerd",
            "mem_regions_cron",
            "mem_regions_containerd-shim",
            "mem_regions_containerd",
            "mem_regions_consul",
            "mem_regions_beam.smp"
       ]


    """ base_input = "/media/paulo-ezequiel/Mestrado/Dados_Coletados/Docker Swarm/manager"
    output_dir = '//media/paulo-ezequiel/Mestrado/Dados_Coletados/Docker Swarm/Plots/PMAP/Manager'

    CriarGraficosIndividuaisPmap(base_input, "swarm-manager_logs", output_dir, folders_swarm)


    base_input = "//media/paulo-ezequiel/Mestrado/Dados_Coletados/Kubernates/manager"
    output_dir = '//media/paulo-ezequiel/Mestrado/Dados_Coletados/Kubernates/Plots/PMAP/Manager'

    CriarGraficosIndividuaisPmap(base_input, "manager_logs", output_dir, folders_kubernates)

    
    base_input = "//media/paulo-ezequiel/Mestrado/Dados_Coletados/Nomad/coleta_total_logs/manager"
    output_dir = '//media/paulo-ezequiel/Mestrado/Dados_Coletados/Nomad/Plots/PMAP/Manager'

    CriarGraficosIndividuaisPmap(base_input, "manager_logs", output_dir, folders_nomad)



    
    base_input = "/media/paulo-ezequiel/Mestrado/Dados_Coletados/Docker Swarm/worker1"
    output_dir = '/media/paulo-ezequiel/Mestrado/Dados_Coletados/Docker Swarm/Plots/PMAP/Worker1'
    
    CriarGraficosIndividuaisPmap(base_input, "swarm-worker1_logs", output_dir, folders_swarm)
    
    
    base_input = "/media/paulo-ezequiel/Mestrado/Dados_Coletados/Kubernates/worker1"
    output_dir = '/media/paulo-ezequiel/Mestrado/Dados_Coletados/Kubernates/Plots/PMAP/Worker1'

    CriarGraficosIndividuaisPmap(base_input, "worker1_logs", output_dir, folders_kubernates)

    
    base_input = "/media/paulo-ezequiel/Mestrado/Dados_Coletados/Nomad/coleta_total_logs/worker1"
    output_dir = '/media/paulo-ezequiel/Mestrado/Dados_Coletados/Nomad/Plots/PMAP/Worker1'

    CriarGraficosIndividuaisPmap(base_input, "worker1_logs", output_dir, folders_nomad)

 """

    
    base_input = "/media/paulo-ezequiel/Mestrado/Dados_Coletados/Docker Swarm/worker2"
    output_dir = '/media/paulo-ezequiel/Mestrado/Dados_Coletados/Docker Swarm/Plots/PMAP/Worker2'
    
    CriarGraficosIndividuaisPmap(base_input, "swarm-worker2_logs", output_dir, folders_swarm)
    
    
    base_input = "/media/paulo-ezequiel/Mestrado/Dados_Coletados/Kubernates/worker2"
    output_dir = '/media/paulo-ezequiel/Mestrado/Dados_Coletados/Kubernates/Plots/PMAP/Worker2'

    CriarGraficosIndividuaisPmap(base_input, "worker2_logs", output_dir, folders_kubernates)

    
    base_input = "/media/paulo-ezequiel/Mestrado/Dados_Coletados/Nomad/coleta_total_logs/worker2"
    output_dir = '/media/paulo-ezequiel/Mestrado/Dados_Coletados/Nomad/Plots/PMAP/Worker2'

    CriarGraficosIndividuaisPmap(base_input, "worker2_logs", output_dir, folders_nomad)





    base_input = "/media/paulo-ezequiel/Mestrado/Dados_Coletados/Docker Swarm/worker3"
    output_dir = '/media/paulo-ezequiel/Mestrado/Dados_Coletados/Docker Swarm/Plots/PMAP/Worker3'
    
    CriarGraficosIndividuaisPmap(base_input, "swarm-worker3_logs", output_dir, folders_swarm)
    
    
    base_input = "/media/paulo-ezequiel/Mestrado/Dados_Coletados/Kubernates/worker3"
    output_dir = '/media/paulo-ezequiel/Mestrado/Dados_Coletados/Kubernates/Plots/PMAP/Worker3'

    CriarGraficosIndividuaisPmap(base_input, "worker3_logs", output_dir, folders_kubernates)

    
    base_input = "/media/paulo-ezequiel/Mestrado/Dados_Coletados/Nomad/coleta_total_logs/worker3"
    output_dir = '/media/paulo-ezequiel/Mestrado/Dados_Coletados/Nomad/Plots/PMAP/Worker3'

    CriarGraficosIndividuaisPmap(base_input, "worker3_logs", output_dir, folders_nomad)
    
   
    
       


