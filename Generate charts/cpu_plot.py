
import pandas as pd
import matplotlib.pyplot as plt
import math
from pymannkendall import original_test
from sklearn.linear_model import TheilSenRegressor
import os

intervals = [
    (0, 12, "green", 0.3),
    (84, 96, "green", 0.3),
    (168, 180, "green", 0.3),
    (252, 264, "green", 0.3),
    (336, 348, "green", 0.3)
]

# Configuração do arquivo
arquivo_log = '//media/paulo-ezequiel/Mestrado/Dados_Coletados/Nomad/coleta_total_logs/worker3/monitor_worker3_cpu.log'
output_dir = '//media/paulo-ezequiel/Mestrado/Dados_Coletados/Nomad/Plots/CPU/Worker3'
#maquina = 'Worker3'

# Cria o diretório de saída se não existir
os.makedirs(output_dir, exist_ok=True)

try:
    # 1. Carregar dados
    print("Lendo arquivo...")
    df = pd.read_csv(arquivo_log, sep=';', skipinitialspace=True)
    df.columns = df.columns.str.strip() # Limpa espaços nos nomes

    # 2. Processar Tempo (Eixo X em Horas)
    df['date_time'] = pd.to_datetime(df['date_time'])
    tempo_inicial = df['date_time'].iloc[0]
    df['horas_decorridas'] = (df['date_time'] - tempo_inicial).dt.total_seconds() / 3600

    # 3. Identificar colunas para plotar
    # Excluímos as colunas de tempo para sobrar apenas as métricas de CPU
    colunas_para_plotar = [col for col in df.columns if col not in ['date_time', 'horas_decorridas','xusr', 'xsoft']]

    # Filtra dados até 100 minutos
    #df = df[df['horas_decorridas'] <= 100]

    # Prepara a variável X para a regressão
    X_completo = df['horas_decorridas'].values.reshape(-1, 1)

    print(f"Gerando {len(colunas_para_plotar)} gráficos individuais...")

    # 5. Loop para gerar cada gráfico individualmente
    for nome_coluna in colunas_para_plotar:
        
        # Cria uma figura individual
        fig, ax = plt.subplots(figsize=(10, 5))
        #fig.suptitle(f'{maquina} - {nome_coluna}', fontsize=16, fontweight='bold')

        # Para métricas de CPU, os valores já são geralmente em porcentagem
        valores_percent = pd.to_numeric(df[nome_coluna], errors='coerce')

        # Plota os dados reais (linha azul)
        ax.plot(df['horas_decorridas'], valores_percent, color='tab:blue', linewidth=2)
        
        # Adiciona intervalos destacados
        for interval in intervals:
            start, end, color, alpha = interval
            ax.axvspan(start, end, color=color, alpha=alpha)

        # --- INÍCIO DA REGRESSÃO LINEAR ---
        # Cria uma máscara para remover possíveis valores nulos (NaN)
        mask = ~valores_percent.isna()
        X_valido = X_completo[mask]
        Y_valido = valores_percent[mask].values

        # Se houver dados válidos, aplica a regressão
        if len(X_valido) > 1:
            modelo = TheilSenRegressor(random_state=42)
            modelo.fit(X_valido, Y_valido) # Treina o modelo
            Y_pred = modelo.predict(X_valido) # Gera a linha de tendência
            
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
            ax.text(
                0.97, 0.95, trend_text,
                transform=ax.transAxes,
                fontsize=10,
                verticalalignment='top',
                horizontalalignment='right',
                bbox=dict(boxstyle="round", alpha=0.8, facecolor='white', edgecolor='grey')
            )

        # Formatação do gráfico
        ax.set_ylabel('Percentage (%)', fontsize=11, fontweight='bold')
        ax.set_xlabel('Hours', fontsize=11, fontweight='bold')
        ax.grid(True, linestyle='--', alpha=0.6)
        
        # Otimização visual
        ax.ticklabel_format(style='plain', axis='y')
        
        # Formata o eixo Y com 2 casas decimais
        ax.yaxis.set_major_formatter(plt.FuncFormatter(lambda x, p: f'{x:.2f}'))
        
        # Adiciona a legenda
        ax.legend(loc='best', fontsize=10)

        # Ajusta o espaçamento
        plt.tight_layout()

        # Salva o gráfico em SVG
        nome_arquivo_svg = os.path.join(output_dir, f'{nome_coluna}.svg')
        
        plt.savefig(nome_arquivo_svg, format='svg', bbox_inches='tight', dpi=150)
        
        plt.close(fig)
        print(f"  ✓ {nome_coluna} - Salvo em SVG")

    print(f"\nTodos os gráficos foram salvos em: {output_dir}")

except FileNotFoundError:
    print(f"Erro: O arquivo '{arquivo_log}' não foi encontrado.")
except Exception as e:
    print(f"Ocorreu um erro: {e}")
    import traceback
    traceback.print_exc()



