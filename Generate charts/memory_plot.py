from sklearn.linear_model import TheilSenRegressor
import pandas as pd
import matplotlib.pyplot as plt
import numpy as np
from pymannkendall import original_test
import os

intervals = [
    (0, 12, "green", 0.3),
    (84, 96, "green", 0.3),
    (168, 180, "green", 0.3),
    (252, 264, "green", 0.3),
    (336, 348, "green", 0.3)
]

# Configuração do arquivo
#arquivo_log = 'E:\\Logs-04-03 a 18-03\\coleta_total_logs\\manager\\monitor_swarm-manager_memoria.log'
arquivo_log = '/media/paulo-ezequiel/Mestrado/Dados_Coletados/Kubernates/worker3/monitor_worker3_memoria.log'

# Pasta onde os SVGs serão salvos (vai criar uma pasta chamada "graficos_svg" no mesmo local do script)
pasta_saida = "/media/paulo-ezequiel/Mestrado/Dados_Coletados/Kubernates/Plots/Memory/Worker3"


# Configuração do arquivo
#arquivo_log = 'E:\\Logs-04-03 a 18-03\\coleta_total_logs\\manager\\monitor_swarm-manager_memoria.log'
arquivo_log = '/media/paulo-ezequiel/Mestrado/Dados_Coletados/Docker Swarm/manager/monitor_swarm-manager_memoria.log'

# Pasta onde os SVGs serão salvos (vai criar uma pasta chamada "graficos_svg" no mesmo local do script)
pasta_saida = "/media/paulo-ezequiel/Mestrado/Dados_Coletados/Docker Swarm/Plots/Memory/Manager"

# Configuração do arquivo
#arquivo_log = 'E:\\Logs-04-03 a 18-03\\coleta_total_logs\\manager\\monitor_swarm-manager_memoria.log'
#arquivo_log = '/media/paulo-ezequiel/Mestrado/Dados_Coletados/Nomad/coleta_total_logs/manager/monitor_manager_memoria.log'

# Pasta onde os SVGs serão salvos (vai criar uma pasta chamada "graficos_svg" no mesmo local do script)
#pasta_saida = "/media/paulo-ezequiel/Mestrado/Dados_Coletados/Nomad/Plots/Memory/Manager"
if not os.path.exists(pasta_saida):
    os.makedirs(pasta_saida)

try:
    # 1. Carregar dados
    print("Lendo arquivo...")
    df = pd.read_csv(arquivo_log, sep=';', skipinitialspace=True)
    df.columns = df.columns.str.strip() # Limpa espaços nos nomes

    # 2. Processar Tempo (Eixo X em Horas)
    df['date_time'] = pd.to_datetime(df['date_time'],format='%Y-%m-%d %H:%M:%S', errors='coerce')
    tempo_inicial = df['date_time'].iloc[0]
    df['horas_decorridas'] = (df['date_time'] - tempo_inicial).dt.total_seconds() / 3600

    # 3. Identificar colunas para plotar
    colunas_para_plotar = [col for col in df.columns if col not in ['date_time', 'horas_decorridas']]
    qtd_graficos = len(colunas_para_plotar)

    print(f"Gerando {qtd_graficos} gráficos individuais em SVG...")

    # Prepara a variável X para a regressão
    X_completo = df['horas_decorridas'].values.reshape(-1, 1)

    # 4. Loop para gerar e salvar CADA gráfico separadamente
    for nome_coluna in colunas_para_plotar:
        #if nome_coluna.strip().lower() != 'swap': continue  
        print(f"Processando: {nome_coluna}...")
        
        # Cria UMA figura nova para este gráfico específico
        fig, ax = plt.subplots(figsize=(10, 5)) 

        
        valores_kb = pd.to_numeric(df[nome_coluna], errors='coerce').astype('Int64')  

        #print(valores_kb)
        if nome_coluna.strip().lower() == 'mem_total': continue  # Pula a coluna 'mem_total' para não plotar

        if nome_coluna.strip().lower() == 'swap':
            
            primeiro_indice_valido = valores_kb.first_valid_index()
            if primeiro_indice_valido is not None:
                valor_inicial = valores_kb.loc[primeiro_indice_valido]
                valores_kb = valor_inicial - valores_kb
        
        # Converte KB para MB
        valores_mb = valores_kb / 1024

        # Plota os dados reais (linha azul)
        ax.plot(df['horas_decorridas'], valores_mb, color='tab:blue', linewidth=5)
        
        # Desenha os intervalos (faixas verdes)
        for interval in intervals:
             start, end, color, alpha = interval
             ax.axvspan(start, end, color=color, alpha=alpha)

        # --- INÍCIO DA REGRESSÃO E MANN-KENDALL ---
        mask = ~valores_mb.isna()
        X_valido = X_completo[mask]
        Y_valido = valores_mb[mask].values

        if len(X_valido) > 1:
            modelo = TheilSenRegressor(random_state=42)
            modelo.fit(X_valido, Y_valido)
            Y_pred = modelo.predict(X_valido)
            
            # Plota a linha vermelha da regressão
            ax.plot(X_valido, Y_pred, color='red', linewidth=2, linestyle='--', label='Trend (Theil-Sen)')

            # --- AJUSTE DE ESCALA (para o texto não sobrepor) ---
            max_y = max(Y_valido.max(), Y_pred.max())
            min_y = min(Y_valido.min(), Y_pred.min())
            margem = (max_y - min_y) * 0.40 
            ax.set_ylim(min_y - (margem * 0.1), max_y + margem)

            # Teste Mann-Kendall (com dropna para evitar erros de valores vazios)
            test_result = original_test(df[nome_coluna].dropna())
            trend_text = (
                    f"trend: {test_result.trend}\n"
                    f"p-value: {test_result.p:.4f}\n"
                    f"z: {test_result.z:.4f}"
                )

            # Adicionar o texto da análise
            ax.text(
                0.97, 0.95, trend_text,
                transform=ax.transAxes,
                fontsize=13,
                verticalalignment='top',      
                horizontalalignment='right',  
                bbox=dict(boxstyle="round", alpha=0.4, facecolor='white', edgecolor='lightgrey')
            )

        # --- FORMATAÇÃO DO GRÁFICO ---
        # Título agora pode carregar o nome principal que antes estava no `fig.suptitle`
        #ax.set_title(f'Swarm Consumo de Memória (Manager) - {nome_coluna}', fontsize=12, fontweight='bold')
        ax.set_ylabel('Megabytes (MB)', fontsize=13)
        ax.set_xlabel('Time (hours)', fontsize=13)
        ax.tick_params(axis='both', labelsize=13)
        ax.set_xticks(range(0, 349, 48))
        ax.grid(True, linestyle='--', alpha=0.6)
        
        ax.ticklabel_format(style='plain', axis='y')
        ax.legend(loc='upper left', fontsize=13)

        # Ajusta o espaçamento interno
        plt.tight_layout()

        # --- SALVAR COMO SVG E FECHAR ---
        # Substitui caracteres problemáticos que possam existir no nome da coluna (ex: barras ou espaços)
        nome_arquivo_seguro = nome_coluna.replace('/', '_').replace('\\', '_').replace(' ', '_')
        caminho_salvar = os.path.join(pasta_saida, f"{nome_arquivo_seguro}.pdf")
        
        # Salva o gráfico em alta qualidade no formato PDF
        plt.savefig(caminho_salvar, format='pdf', bbox_inches='tight')
        
        # OBRIGATÓRIO: Fecha a figura para não consumir toda a memória RAM do PC durante o loop
        plt.close(fig)

    print(f"\nSucesso! Todos os gráficos foram salvos na pasta: '{pasta_saida}'")

except FileNotFoundError:
    print(f"Erro: O arquivo '{arquivo_log}' não foi encontrado.")
except Exception as e:
    print(f"Ocorreu um erro: {e}")