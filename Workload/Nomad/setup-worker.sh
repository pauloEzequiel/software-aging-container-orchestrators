#!/bin/bash

# Exit on error
set -e

# Atualiza o sistema
sudo apt-get update
sudo apt-get upgrade -y

sudo mkdir -p /shared
sudo chown vagrant:vagrant /shared

# Instala dependências
sudo apt-get install -y unzip wget jq docker.io
sudo systemctl enable docker
sudo systemctl start docker

# Instala Nomad
NOMAD_VERSION="1.8.2"
wget -O nomad.zip https://releases.hashicorp.com/nomad/${NOMAD_VERSION}/nomad_${NOMAD_VERSION}_linux_amd64.zip || { echo "Failed to download Nomad"; exit 1; }
sudo unzip nomad.zip
sudo mv nomad /usr/local/bin/
nomad --version

# Instala Consul
CONSUL_VERSION="1.18.2"
wget -O consul.zip https://releases.hashicorp.com/consul/${CONSUL_VERSION}/consul_${CONSUL_VERSION}_linux_amd64.zip || { echo "Failed to download Consul"; exit 1; }
sudo unzip consul.zip
sudo mv consul /usr/local/bin/
consul --version

# Cria diretórios para Nomad e Consul
sudo mkdir -p /etc/nomad.d /var/lib/nomad
sudo mkdir -p /etc/consul.d /var/lib/consul
sudo chmod 755 /etc/nomad.d /var/lib/nomad /etc/consul.d /var/lib/consul

# Configura Nomad
HOSTNAME=$(hostname)
case $HOSTNAME in
  worker1) IP="192.168.56.11" ;;
  worker2) IP="192.168.56.12" ;;
  worker3) IP="192.168.56.13" ;;
esac

cat <<EOF | sudo tee /etc/nomad.d/nomad.hcl
datacenter = "dc1"
data_dir   = "/var/lib/nomad"

client {
  enabled = true
  servers = ["192.168.56.10:4647"]
}

bind_addr = "0.0.0.0"
advertise {
  http = "$IP:4646"
  rpc  = "$IP:4647"
  serf = "$IP:4648"
}

consul {
  address = "$IP:8500"
}
EOF

# Configura Consul
cat <<EOF | sudo tee /etc/consul.d/consul.hcl
datacenter = "dc1"
data_dir   = "/var/lib/consul"
server     = false
bind_addr  = "$IP"
client_addr = "0.0.0.0"
retry_join = ["192.168.56.10"]
connect { 
  enabled = true
}

ports {
  grpc = 8502
}
EOF

# Configura serviços systemd para Nomad
cat <<EOF | sudo tee /etc/systemd/system/nomad.service
[Unit]
Description=Nomad
Documentation=https://www.nomadproject.io/docs/
Wants=network-online.target
After=network-online.target

[Service]
ExecStart=/usr/local/bin/nomad agent -config=/etc/nomad.d/nomad.hcl
Restart=always
KillMode=process

[Install]
WantedBy=multi-user.target
EOF

# Configura serviços systemd para Consul
cat <<EOF | sudo tee /etc/systemd/system/consul.service
[Unit]
Description=Consul
Documentation=https://www.consul.io/docs/
Wants=network-online.target
After=network-online.target

[Service]
ExecStart=/usr/local/bin/consul agent -config-dir=/etc/consul.d
Restart=always
KillMode=process

[Install]
WantedBy=multi-user.target
EOF

# Corrige permissões
sudo chmod 644 /etc/nomad.d/nomad.hcl /etc/consul.d/consul.hcl
sudo chmod 644 /etc/systemd/system/nomad.service /etc/systemd/system/consul.service

# Recarrega systemd
sudo systemctl daemon-reload

# Inicia serviços
sudo systemctl enable nomad
sudo systemctl start nomad
sudo systemctl enable consul
sudo systemctl start consul
