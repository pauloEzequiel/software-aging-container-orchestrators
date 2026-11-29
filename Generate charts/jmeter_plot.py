import pandas as pd
import matplotlib.pyplot as plt
from pathlib import Path
from sklearn.linear_model import TheilSenRegressor
from pymannkendall import original_test


intervals = [
    (0, 12, "green", 0.3),
    (84, 96, "green", 0.3),
    (168, 180, "green", 0.3),
    (252, 264, "green", 0.3),
    (336, 348, "green", 0.3)
]

def plot_jmeter(folder, file_name, ignore_chunck=False, chunk_size=10000000, throughput_interval=60):
    if not ignore_chunck:
        chunks = pd.read_csv(folder.joinpath(file_name), chunksize=chunk_size, low_memory=False, sep=",")

        # DataFrame acumulativo para todas as chunks
        df_total = pd.DataFrame()
        for i, chunk in enumerate(chunks):
            print(f'Processing chunk {i}')
            # Acumula os dados do chunk no dataframe total
            df_total = pd.concat([df_total, chunk], ignore_index=True)
    else:
        df_total = pd.read_csv(folder.joinpath(file_name), low_memory=False, sep=",")


    print(df_total)

    # Converter 'timeStamp' para segundos (relativos ao início)
    df_total['timeStamp'] = (df_total['timeStamp'] - df_total['timeStamp'].min()) / 1000  # Em segundos

    # Gerar as métricas gerais
    metricas_geral = calcular_metricas(df_total)
    print("General metrics (considering all chunks):")
    for key, value in metricas_geral.items():
        print(f"{key}: {value}")

    # Obter os labels únicos da coluna 'label'
    unique_labels = df_total['label'].unique()

    #file_path = folder.joinpath(file_name)
    img_folder = folder.joinpath('plots_img/jmeter')
    img_folder.mkdir(parents=True, exist_ok=True)

    # Gerar gráficos de série temporal para cada label
    for label in unique_labels:
        continue  # Remover esta linha se quiser gerar gráficos para cada label
        df_label = df_total[df_total['label'] == label]

        # Gerar o gráfico de série temporal para o label específico
        plt.figure(figsize=(10, 6))
        plt.plot(df_label['timeStamp'] / 3600, df_label['elapsed'], label=f'Response Time (ms) - {label}', color='blue')

        for interval in intervals:
           start, end, color, alpha = interval
           plt.axvspan(start, end, color=color, alpha=alpha) 

        # Configurações do gráfico
        plt.title(f'Time Series of Response Time - {label}')
        plt.xlabel('Time (hours)')
        plt.ylabel('Response Time (Milliseconds)')
        plt.grid(True)
        plt.legend()

        # Exibir o gráfico
        plt.tight_layout()
        plt.savefig(img_folder.joinpath(f"Time Series of Response Time - {label}.svg"), format='svg', bbox_inches='tight')
        #plt.show()

    # Gerar o gráfico de série temporal geral (todos os labels juntos)
    plt.figure(figsize=(10, 6))
    plt.plot(df_total['timeStamp'] / 3600, df_total['elapsed'], label='Overall Response Time (ms)', color='blue')
    for interval in intervals:
        start, end, color, alpha = interval
        plt.axvspan(start, end, color=color, alpha=alpha) 


    
    # valid_mask = df_total['elapsed'].notna()
    # if valid_mask.any():
    #     x_horas = (df_total.loc[valid_mask, 'timeStamp'] / 3600.0).to_numpy(dtype=float)
    #     y_elapsed = df_total.loc[valid_mask, 'elapsed'].to_numpy(dtype=float)

    #     # Calcula Regressão e Mann-Kendall apenas se houver dados suficientes
    #     if x_horas.size > 1:
    #         x_modelo = x_horas.reshape(-1, 1)

    #         # Regressão Theil-Sen
    #         modelo = TheilSenRegressor(random_state=42)
    #         modelo.fit(x_modelo, y_elapsed)
    #         y_pred = modelo.predict(x_modelo)
    #         plt.plot(x_horas, y_pred, color='red', linewidth=2, linestyle='--', label='Trend (Theil-Sen)')

    #         # Estatística Mann-Kendall
    #         test_result = original_test(y_elapsed)
    #         trend_text = (
    #             f"Trend: {test_result.trend}\n"
    #             f"p-value: {test_result.p:.4f}\n"
    #             f"z-score: {test_result.z:.4f}"
    #         )

    #         # Caixa de texto com as estatísticas
    #         plt.text(
    #             0.29, 0.89, trend_text,
    #             transform=plt.transAxes,
    #             fontsize=13,
    #             verticalalignment='top',
    #             horizontalalignment='right',
    #             bbox=dict(boxstyle="round", alpha=0.8, facecolor='white', edgecolor='grey')
    #         )

    # Configurações do gráfico geral
    #plt.title('Time Series of Overall Response Time')
    ax = plt.gca()
    ax.set_xlabel('Time (hours)', fontsize=13)
    ax.set_ylabel('Response Time (Milliseconds)', fontsize=13)
    ax.tick_params(axis='both', labelsize=13)
    ax.set_xticks(range(0, 350, 48))
    #ax.set_ylim(-3, 8000)
    ax.grid(True)
    ax.legend()

    # Exibir o gráfico geral
    plt.tight_layout()
    plt.savefig(img_folder.joinpath('Time Series of Overall Response Time.pdf'), format='pdf', bbox_inches='tight')
    #plt.show()

    # Adiciona a coluna de intervalo de tempo em minutos
    df_total['timeBucket'] = (df_total['timeStamp'] // throughput_interval) * throughput_interval

    # Calcular a vazão em cada intervalo de tempo
    throughput_df = df_total.groupby('timeBucket').size().reset_index(name='Throughput')

    # Gerar o gráfico de série temporal da vazão
    plt.figure(figsize=(10, 6))
    plt.plot(throughput_df['timeBucket'] / 3600, throughput_df['Throughput'], label='Throughput (requests/interval)', color='purple')
    for interval in intervals:
        start, end, color, alpha = interval
        plt.axvspan(start, end, color=color, alpha=alpha) 

    # Configurações do gráfico de vazão
    plt.title('Time Series of Throughput')
    plt.xlabel('Time (hours)')
    plt.ylabel(f'Throughput (requests per {throughput_interval} seconds)')
    plt.grid(True)
    plt.legend()

    # Exibir o gráfico de vazão
    plt.tight_layout()
    plt.savefig(img_folder.joinpath('Time Series of Throughput.pdf'),format='pdf', bbox_inches='tight')
    #plt.show()
    return 1

def calcular_metricas(df):
    metricas = {}

    # Amostras (# Samples)
    metricas['# Samples'] = df.shape[0]

    # Média (Mean)
    metricas['Mean'] = df['elapsed'].mean() / 1000  # Converte para segundos

    # Min (Minimum)
    metricas['Min'] = df['elapsed'].min() / 1000  # Converte para segundos

    # Max (Maximum)
    metricas['Max'] = df['elapsed'].max() / 1000  # Converte para segundos

    # Desvio Padrão (Standard Deviation)
    metricas['Standard Deviation'] = df['elapsed'].std() / 1000  # Converte para segundos

    # Contagem de Erros (Number of Errors)
    metricas['Error Count'] = df[df['success'] == False].shape[0]

    # % de Erro (Percentage of Errors)
    metricas['Error Percentage'] = (metricas['Error Count'] / metricas['# Samples']) * 100

    # Vazão (Throughput)
    total_time = (df['timeStamp'].max() - df['timeStamp'].min())  # Em segundos
    metricas['Throughput'] = metricas['# Samples'] / total_time if total_time > 0 else 0

    return metricas


#execucao
folder = Path("/media/paulo-ezequiel/Mestrado/Dados_Coletados/Kubernates/client-jmeter")
ploted = plot_jmeter(folder, file_name="jmeter_workload.csv", chunk_size=5000000)