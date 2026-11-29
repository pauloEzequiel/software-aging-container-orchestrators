#!/bin/bash

# ================================
# Instalação Global do Apache JMeter
# ================================

JMETER_VERSION="5.6.3"
JMETER_FOLDER="apache-jmeter-$JMETER_VERSION"
JMETER_TGZ="${JMETER_FOLDER}.tgz"
# Usando o archive.apache.org pois os links do dlcdn expiram/mudam
JMETER_URL="https://archive.apache.org/dist/jmeter/binaries/${JMETER_TGZ}"
INSTALL_DIR="/opt"

echo "🔄 Atualizando repositórios e instalando Java..."
sudo apt update -y && sudo apt install openjdk-11-jre wget -y

echo "📥 Baixando Apache JMeter $JMETER_VERSION..."
# -c permite retomar o download se cair; -L segue redirecionamentos
sudo wget -c -L "$JMETER_URL" -P /tmp

if [[ ! -f "/tmp/$JMETER_TGZ" ]]; then
    echo "❌ Erro: Falha ao baixar o arquivo $JMETER_TGZ"
    exit 1
fi

echo "📦 Extraindo arquivos para $INSTALL_DIR..."
# Extraímos para /opt para ser uma instalação global de verdade
sudo tar -xzf "/tmp/$JMETER_TGZ" -C $INSTALL_DIR

echo "🧹 Limpando arquivo temporário..."
sudo rm "/tmp/$JMETER_TGZ"

echo "🔧 Configurando variáveis de ambiente..."
# Corrigido o caminho para apontar para /opt
sudo tee /etc/profile.d/jmeter.sh > /dev/null <<EOF
export JMETER_HOME="$INSTALL_DIR/$JMETER_FOLDER"
export PATH="\$PATH:\$JMETER_HOME/bin"
EOF

sudo chmod +x /etc/profile.d/jmeter.sh

echo "✅ Testando instalação..."
# Usamos o caminho completo para o primeiro teste, pois o 'source' 
# em scripts as vezes não reflete na shell atual do terminal imediatamente
$INSTALL_DIR/$JMETER_FOLDER/bin/jmeter -v

if [[ $? -eq 0 ]]; then
    echo "🚀 JMeter instalado com sucesso em $INSTALL_DIR/$JMETER_FOLDER"
    echo "DICA: Saia e entre novamente no SSH (ou rode 'source /etc/profile.d/jmeter.sh') para usar o comando 'jmeter' de qualquer lugar."
else
    echo "⚠️ Erro na instalação do JMeter."
    exit 1
fi

#configurar ip manualmente
#sudo ip addr add 192.168.56.14/24 dev eth1
#sudo ip link set eth1 up