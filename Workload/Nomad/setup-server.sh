#!/bin/bash

# Exit on error
set -e

# Atualiza o sistema
sudo sed -i 's|mirrors.edge.kernel.org/ubuntu|archive.ubuntu.com/ubuntu|g' /etc/apt/sources.list

echo 'Acquire::ForceIPv4 "true";' | sudo tee /etc/apt/apt.conf.d/99force-ipv4
sudo rm -rf /var/lib/apt/lists/*

sudo apt-get update
sudo apt-get upgrade -y

# Instala dependências
sudo apt-get install -y unzip wget jq docker.io
sudo systemctl enable docker
sudo systemctl start docker

sudo mkdir -p /shared
sudo chown vagrant:vagrant /shared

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
cat <<EOF | sudo tee /etc/nomad.d/nomad.hcl
datacenter = "dc1"
data_dir   = "/var/lib/nomad"

server {
  enabled          = true
  bootstrap_expect = 1
}

bind_addr = "0.0.0.0"
advertise {
  http = "192.168.56.10:4646"
  rpc  = "192.168.56.10:4647"
  serf = "192.168.56.10:4648"
}

consul {
  address = "192.168.56.10:8500"
}
EOF

# Configura Consul
cat <<EOF | sudo tee /etc/consul.d/consul.hcl
datacenter = "dc1"
data_dir   = "/var/lib/consul"
server     = true

bind_addr  = "192.168.56.10"
client_addr = "0.0.0.0"
connect {
  enabled = true
}

ports {
  grpc = 8502
}

ui_config {
  enabled = true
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

# Copia o job de teste
cat <<EOF >/home/vagrant/example.nomad
job "example" {
  datacenters = ["dc1"]
  type        = "service"
  group "cache" {
    count = 1
    task "redis" {
      driver = "docker"
      config {
        image = "redis:latest"
        port_map {
          db = 6379
        }
      }
      resources {
        cpu    = 500
        memory = 256
      }
      service {
        name = "redis-cache"
        port = "db"
        check {
          type     = "tcp"
          port     = "db"
          interval = "10s"
          timeout  = "2s"
        }
      }
    }
  }
}
EOF
sudo chown vagrant:vagrant /home/vagrant/example.nomad
