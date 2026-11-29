#!/bin/bash

set -e

echo "🔎 Removendo configurações antigas do ddebs..."
sudo rm -f /etc/apt/sources.list.d/*ddebs*
sudo sed -i '/ddebs/d' /etc/apt/sources.list

echo "🔐 Instalando chave GPG do repositório ddebs..."
sudo mkdir -p /usr/share/keyrings

curl -fsSL https://ddebs.ubuntu.com/dbgsym-release-key.asc \
| sudo gpg --dearmor -o /usr/share/keyrings/ubuntu-dbgsym.gpg

echo "📦 Criando arquivo do repositório..."
sudo tee /etc/apt/sources.list.d/ddebs.list > /dev/null <<EOF
deb [signed-by=/usr/share/keyrings/ubuntu-dbgsym.gpg] http://ddebs.ubuntu.com jammy main restricted universe multiverse
deb [signed-by=/usr/share/keyrings/ubuntu-dbgsym.gpg] http://ddebs.ubuntu.com jammy-updates main restricted universe multiverse
deb [signed-by=/usr/share/keyrings/ubuntu-dbgsym.gpg] http://ddebs.ubuntu.com jammy-proposed main restricted universe multiverse
EOF

echo "🧹 Limpando cache antigo do APT..."
sudo rm -rf /var/lib/apt/lists/*

echo "🔄 Atualizando lista de pacotes..."
sudo apt update

echo "✅ Repositório ddebs instalado com sucesso!"

# Instala o stress-ng se não tiveres
#sudo apt install stress-ng
# Corre um teste de stress de memória por 60 segundos
#stress-ng --vm 2 --vm-bytes 80% --timeout 60s


sudo apt install linux-image-$(uname -r)-dbgsym
sudo apt install systemtap systemtap-runtime linux-headers-$(uname -r)
sudo apt install gcc -y


