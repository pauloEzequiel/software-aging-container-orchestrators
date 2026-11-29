import pandas as pd
import matplotlib.pyplot as plt
import math
import numpy as np
import os
from sklearn.linear_model import TheilSenRegressor
from pymannkendall import original_test
from matplotlib.offsetbox import AnchoredText



intervals = [
        (0, 12, "green", 0.3),
        (84, 96, "green", 0.3),
        (168, 180, "green", 0.3),
        (252, 264, "green", 0.3),
        (336, 348, "green", 0.3)
    ]

import numpy as np

def adicionar_texto_automatico(ax, texto):
    todos_x, todos_y = [], []
    
    # Coleta pontos de linhas
    for linha in ax.get_lines():
        todos_x.extend(linha.get_xdata())
        todos_y.extend(linha.get_ydata())
        
    # Coleta pontos de dispersão (scatter)
    for colecao in ax.collections:
        offsets = colecao.get_offsets()
        if len(offsets) > 0:
            todos_x.extend(offsets[:, 0])
            todos_y.extend(offsets[:, 1])

    todos_x = np.array(todos_x, dtype=float)
    todos_y = np.array(todos_y, dtype=float)

    # Limites e centro do gráfico (corrigido com [0] e)
    xlim = ax.get_xlim()
    ylim = ax.get_ylim()
    x_meio = (xlim[0] + xlim[1]) / 2
    y_meio = (ylim[0] + ylim[1]) / 2

    # Conta quantos pontos existem em cada quadrante
    q_sup_dir = np.sum((todos_x >= x_meio) & (todos_y >= y_meio))
    q_sup_esq = np.sum((todos_x < x_meio) & (todos_y >= y_meio))
    q_inf_dir = np.sum((todos_x >= x_meio) & (todos_y < y_meio))
    q_inf_esq = np.sum((todos_x < x_meio) & (todos_y < y_meio))

    # Escolhe o quadrante com menos pontos
    opcoes = [
        (q_sup_dir, 0.97, 0.97, 'right', 'top'),
        (q_sup_esq, 0.03, 0.97, 'left', 'top'),
        (q_inf_dir, 0.97, 0.03, 'right', 'bottom'),
        (q_inf_esq, 0.03, 0.03, 'left', 'bottom')
    ]
    _, x_pos, y_pos, ha, va = min(opcoes, key=lambda item: item[0])

    # Plota a caixa de texto no canto mais vazio
    ax.text(
        x_pos, y_pos, texto,
        transform=ax.transAxes,
        fontsize=13,
        verticalalignment=va,
        horizontalalignment=ha,
        bbox=dict(boxstyle='round', alpha=0.8, facecolor='white', edgecolor='grey')
    )




def gerar_graficos_individuais(caminho_arquivo,output_dir,process,orquestrador,maquina,limite_horas=348):
    """
    Gera gráficos individuais para todas as colunas do log do processo.
    """
    try:
        print(f"Lendo arquivo: {caminho_arquivo}...")
        # 1. Carregar dados
        df = pd.read_csv(caminho_arquivo, sep=';', skipinitialspace=True, on_bad_lines='skip')
        df.columns = df.columns.str.strip()
        df = df[df['date_time'].str.strip() != 'date_time']
        # 2. Processar Tempo
        df['date_time'] = pd.to_datetime(df['date_time'], format='%d-%m-%Y-%H:%M:%S', errors='coerce')
        df.dropna(subset=['date_time'], inplace=True)
        if df.empty:
            print(f"Nenhum dado válido para plotar após a limpeza de datas em {caminho_arquivo}.")
            return
        tempo_inicial = df['date_time'].iloc[0]
        df['horas_decorridas'] = (df['date_time'] - tempo_inicial).dt.total_seconds() / 3600
        # --- Filtro de Limite de Horas ---
        df = df[df['horas_decorridas'] <= limite_horas]
        if df.empty:
            print(f"Nenhum dado para plotar após filtrar por limite de horas em {caminho_arquivo}.")
            return
        # 3. Identificar colunas para plotar
        colunas_ignorar = ['date_time', 'horas_decorridas']
        colunas_para_plotar = [col for col in df.columns if col not in colunas_ignorar]
        if len(colunas_para_plotar) == 0:
            print(f"Nenhuma coluna de métrica para plotar em {caminho_arquivo}.")
            return
        # Criar diretório de saída (fornecido pelo chamador)
        os.makedirs(output_dir, exist_ok=True)
        print(f"Gerando {len(colunas_para_plotar)} gráficos individuais...")
        X_completo = df['horas_decorridas'].values.reshape(-1, 1)
        # 4. Loop para gerar cada gráfico individualmente
        for nome_coluna in colunas_para_plotar:
            #if nome_coluna not in ['vmrss','swap']: continue  # Ignora colunas que não são métricas de memória
            # Cria uma figura individual
            fig, ax = plt.subplots(figsize=(10, 6))
   
            # Lógica para converter unidades
            dados_plot = pd.to_numeric(df[nome_coluna], errors='coerce')
            label_y = "Value"
            # Se for memória (VMRSS ou VSZ), converte KB -> MB
            if nome_coluna in ['vmrss', 'vsz', 'swap']:
                dados_plot = dados_plot / 1024
                label_y = "Megabytes (MB)"
            elif nome_coluna in ['cpu', 'system', 'usr', 'mem']:
                label_y = "Percentage (%)"
            # Plota a linha
            ax.plot(df['horas_decorridas'], dados_plot, color='tab:blue', linewidth=4)
            for interval in intervals:
                start, end, color, alpha = interval
                ax.axvspan(start, end, color=color, alpha=alpha)
        
            # --- INÍCIO DA REGRESSÃO LINEAR ---
            mask = ~dados_plot.isna()
            X_valido = X_completo[mask]
            Y_valido = dados_plot[mask].values
            # Se houver dados válidos, aplica a regressão
            if len(X_valido) > 1:
                modelo = TheilSenRegressor(random_state=42)
                modelo.fit(X_valido, Y_valido)
                Y_pred = modelo.predict(X_valido)
            
                # Plota a linha vermelha da regressão
                ax.plot(X_valido, Y_pred, color='red', linewidth=2, linestyle='--', label='Trend (Theil-Sen)')
                # --- ANÁLISE MANN-KENDALL ---
                test_result = original_test(df[nome_coluna])
                trend_text = (
                    f"Trend: {test_result.trend}\n"
                    f"p-value: {test_result.p:.4f}\n"
                    f"z-score: {test_result.z:.4f}"
                )
                # Adicionar o texto da análise Mann-Kendall no gráfico
                adicionar_texto_automatico(ax, trend_text)
                
            # Formatação
            ax.set_ylabel(label_y, fontsize=13, fontweight='bold')
            ax.set_xlabel('Time(hours)', fontsize=13, fontweight='bold')
            ax.tick_params(axis='both', labelsize=13)
            ax.grid(True, linestyle='--', alpha=0.6)
            ax.ticklabel_format(style='plain', axis='y')
        
            # Formata o eixo Y com 2 casas decimais
            ax.yaxis.set_major_formatter(plt.FuncFormatter(lambda x, p: f'{x:.2f}'))
        
            # Adiciona a legenda
            ax.legend(loc='best', fontsize=13)
            # Ajusta o espaçamento
            plt.tight_layout()
            # Salva o gráfico em SVG e PNG
            nome_arquivo_svg = os.path.join(output_dir, f'{orquestrador}_{process}_{nome_coluna}_{maquina}.pdf')
           # nome_arquivo_png = os.path.join(output_dir, f'{nome_coluna}.png')
            plt.savefig(nome_arquivo_svg, format='pdf', bbox_inches='tight', dpi=300)
            #plt.savefig(nome_arquivo_png, format='png', bbox_inches='tight', dpi=150)
        
            plt.close(fig)
            print(f"  ✓ {nome_coluna} - Salvo em PDF: {nome_arquivo_svg}")
        print(f"\nTodos os gráficos foram salvos em: {output_dir}")
    except FileNotFoundError:
        print(f"Erro: O arquivo '{caminho_arquivo}' não foi encontrado.")
    except Exception as e:
        print(f"Ocorreu um erro: {e}")
        import traceback
        traceback.print_exc()
# ==========================================
# EXECUÇÃO (padrão semelhante aos scripts de memória/cpu)
# ==========================================
if __name__ == '__main__':
    #arquivo_log = 'C:\\Users\\paulo\\OneDrive\\Documentos\\experimentos\\aging-experiment\\shared\\Resultados-sem-aging\\monitor_manager_simulate_aging.log'
    #output_dir = 'C:\\Users\\paulo\\OneDrive\\Documentos\\experimentos\\aging-experiment\\shared\\Resultados-sem-aging\\process_plots_'
    #gerar_graficos_individuais(arquivo_log, 'aging', 'Manager', output_dir, limite_horas=100)

    folders = [              
     'beam.smp.log',
     'containerd.log',
     'containerd-shim.log',
     'dockerd.log',
     'fwupd.log',
     'java.log',
     'multipathd.log',
     'mysqld.log',
     'networkd-dispat.log',
     'packagekitd.log',
     'polkitd.log',
     'snapd.log',
     'sshd.log',
     'stap.log',
     'systemd-journal.log',
     'systemd.log',
     'systemd-resolve.log',
     'udisksd.log',
     'unpigz.log'

   ]
    base = "//media/paulo-ezequiel/Mestrado/Dados_Coletados/Docker Swarm/manager/monitor_swarm-manager_"
    output_dir = '//media/paulo-ezequiel/Mestrado/Dados_Coletados/Docker Swarm/Plots/Process/manager/'
    for folder in folders:
         # Extrair nome curto para a pasta de saída (removendo prefixos/sufixos)
         process_name = folder.replace(".log", "")
       
         print(f"\nProcessando pasta: {base}{folder} -> Processo: {process_name}")
         gerar_graficos_individuais(f'{base}{folder}', f'{output_dir}{process_name}', process_name, 'swarm', 'manager', limite_horas=348)


    
    base = "//media/paulo-ezequiel/Mestrado/Dados_Coletados/Docker Swarm/worker1/monitor_swarm-worker1_"
    output_dir = '//media/paulo-ezequiel/Mestrado/Dados_Coletados/Docker Swarm/Plots/Process/Worker1/'
    for folder in folders:
         # Extrair nome curto para a pasta de saída (removendo prefixos/sufixos)
         process_name = folder.replace(".log", "")
       
         print(f"\nProcessando pasta: {base}{folder} -> Processo: {process_name}")
         gerar_graficos_individuais(f'{base}{folder}', f'{output_dir}{process_name}', process_name, 'swarm', 'worker1', limite_horas=348)

    base = "//media/paulo-ezequiel/Mestrado/Dados_Coletados/Docker Swarm/worker2/monitor_swarm-worker2_"
    output_dir = '//media/paulo-ezequiel/Mestrado/Dados_Coletados/Docker Swarm/Plots/Process/Worker2/'
    for folder in folders:
         # Extrair nome curto para a pasta de saída (removendo prefixos/sufixos)
         process_name = folder.replace(".log", "")
       
         print(f"\nProcessando pasta: {base}{folder} -> Processo: {process_name}")
         gerar_graficos_individuais(f'{base}{folder}', f'{output_dir}{process_name}', process_name, 'swarm', 'worker2', limite_horas=348)


    base = "//media/paulo-ezequiel/Mestrado/Dados_Coletados/Docker Swarm/worker3/monitor_swarm-worker3_"
    output_dir = '//media/paulo-ezequiel/Mestrado/Dados_Coletados/Docker Swarm/Plots/Process/Worker3/'
    for folder in folders:
         # Extrair nome curto para a pasta de saída (removendo prefixos/sufixos)
         process_name = folder.replace(".log", "")
       
         print(f"\nProcessando pasta: {base}{folder} -> Processo: {process_name}")
         gerar_graficos_individuais(f'{base}{folder}', f'{output_dir}{process_name}', process_name, 'swarm', 'worker3', limite_horas=348) 


if __name__ == '__main__':
    folders_kubernates = [              

      'beam.smp.log',
      'bird.log',
      'calico-node.log',
      'containerd.log',
      'containerd-shim.log',
      'coredns.log',
      'dockerd.log',
      'etcd.log',
      'java.log',
      'kube-apiserver.log',
      'kube-controller.log',
      'kubelet.log',
      'kube-proxy.log',
      'kube-scheduler.log',
      'redis-server.log',
      'snapd.log'

      ]

    base = "//media/paulo-ezequiel/Mestrado/Dados_Coletados/Kubernates/manager/monitor_manager_"
    output_dir = '//media/paulo-ezequiel/Mestrado/Dados_Coletados/Kubernates/Plots/Process/Manager/'
    for folder in folders_kubernates:
             # Extrair nome curto para a pasta de saída (removendo prefixos/sufixos)
             process_name = folder.replace(".log", "")
           
             print(f"\nProcessando pasta: {base}{folder} -> Processo: {process_name}")
             gerar_graficos_individuais(f'{base}{folder}', f'{output_dir}{process_name}', process_name, 'kubernates', 'manager', limite_horas=348)

    base = "//media/paulo-ezequiel/Mestrado/Dados_Coletados/Kubernates/worker1/monitor_worker1_"
    output_dir = '//media/paulo-ezequiel/Mestrado/Dados_Coletados/Kubernates/Plots/Process/Worker1/'
    for folder in folders_kubernates:
         # Extrair nome curto para a pasta de saída (removendo prefixos/sufixos)
         process_name = folder.replace(".log", "")
       
         print(f"\nProcessando pasta: {base}{folder} -> Processo: {process_name}")
         gerar_graficos_individuais(f'{base}{folder}', f'{output_dir}{process_name}', process_name, 'kubernates', 'worker1', limite_horas=348)

    base = "//media/paulo-ezequiel/Mestrado/Dados_Coletados/Kubernates/worker2/monitor_worker2_"
    output_dir = '//media/paulo-ezequiel/Mestrado/Dados_Coletados/Kubernates/Plots/Process/Worker2/'
    for folder in folders_kubernates:
         # Extrair nome curto para a pasta de saída (removendo prefixos/sufixos)
         process_name = folder.replace(".log", "")
       
         print(f"\nProcessando pasta: {base}{folder} -> Processo: {process_name}")
         gerar_graficos_individuais(f'{base}{folder}', f'{output_dir}{process_name}', process_name, 'kubernates', 'worker2', limite_horas=348)

    base = "/media/paulo-ezequiel/Mestrado/Dados_Coletados/Kubernates/worker3/monitor_worker3_"
    output_dir = '/media/paulo-ezequiel/Mestrado/Dados_Coletados/Kubernates/Plots/Process/Worker3/'
    for folder in folders_kubernates:
         # Extrair nome curto para a pasta de saída (removendo prefixos/sufixos)
         process_name = folder.replace(".log", "")
       
         print(f"\nProcessando pasta: {base}{folder} -> Processo: {process_name}")
         gerar_graficos_individuais(f'{base}{folder}', f'{output_dir}{process_name}', process_name, 'kubernates', 'worker3', limite_horas=348)



    folders_nomad = [              
    
        'manager.log',  
        'beam.smp.log',
        'consul.log',
        'containerd.log',
        'containerd-shim.log',
        'cron.log',
        'dockerd.log',
        'docker.log',
        'docker-proxy.log',
        'erl_child_setup.log',
        'java.log',
        'multipathd.log',
        'mysqld.log',
        'netns.log',
        'nomad.log',
        'postgres.log',
        'redis-server.log',
        'systemd.log',
    
          ]
    
    base = "/media/paulo-ezequiel/Mestrado/Dados_Coletados/Nomad/coleta_total_logs/manager/monitor_manager_"
    output_dir = '/media/paulo-ezequiel/Mestrado/Dados_Coletados/Nomad/Plots/Process/Manager/'
    for folder in folders_nomad:
             # Extrair nome curto para a pasta de saída (removendo prefixos/sufixos)
             process_name = folder.replace(".log", "")
           
             print(f"\nProcessando pasta: {base}{folder} -> Processo: {process_name}")
             gerar_graficos_individuais(f'{base}{folder}', f'{output_dir}{process_name}', process_name, 'nomad', 'manager', limite_horas=348)

    base = "/media/paulo-ezequiel/Mestrado/Dados_Coletados/Nomad/coleta_total_logs/worker1/monitor_worker1_"
    output_dir = '/media/paulo-ezequiel/Mestrado/Dados_Coletados/Nomad/Plots/Process/Worker1/'
    for folder in folders_nomad:
         # Extrair nome curto para a pasta de saída (removendo prefixos/sufixos)
         process_name = folder.replace(".log", "")
       
         print(f"\nProcessando pasta: {base}{folder} -> Processo: {process_name}")
         gerar_graficos_individuais(f'{base}{folder}', f'{output_dir}{process_name}', process_name, 'nomad', 'worker1', limite_horas=348)

    base = "///media/paulo-ezequiel/Mestrado/Dados_Coletados/Nomad/coleta_total_logs/worker2/monitor_worker2_"
    output_dir = '/media/paulo-ezequiel/Mestrado/Dados_Coletados/Nomad/Plots/Process/Worker2/'
    for folder in folders_nomad:
         # Extrair nome curto para a pasta de saída (removendo prefixos/sufixos)
         process_name = folder.replace(".log", "")
       
         print(f"\nProcessando pasta: {base}{folder} -> Processo: {process_name}")
         gerar_graficos_individuais(f'{base}{folder}', f'{output_dir}{process_name}', process_name, 'nomad', 'worker2', limite_horas=348)

    base = "///media/paulo-ezequiel/Mestrado/Dados_Coletados/Nomad/coleta_total_logs/worker3/monitor_worker3_"
    output_dir = '/media/paulo-ezequiel/Mestrado/Dados_Coletados/Nomad/Plots/Process/Worker3/'
    for folder in folders_nomad:
         # Extrair nome curto para a pasta de saída (removendo prefixos/sufixos)
         process_name = folder.replace(".log", "")
       
         print(f"\nProcessando pasta: {base}{folder} -> Processo: {process_name}")
         gerar_graficos_individuais(f'{base}{folder}', f'{output_dir}{process_name}', process_name, 'nomad', 'worker3', limite_horas=348)
    





