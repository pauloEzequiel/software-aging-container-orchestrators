#!/bin/bash

set -x  # Enable verbose mode for debugging

ROLE=$1

# Update system and install prerequisites
sudo apt-get update -y
sudo apt-get install -y apt-transport-https ca-certificates curl software-properties-common openssl cron

# Install Docker
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
sudo apt-get update -y
sudo apt-get install -y docker-ce docker-ce-cli containerd.io

# Add vagrant user to docker group
sudo usermod -aG docker vagrant

# Enable and start Docker service
sudo systemctl enable docker
sudo systemctl start docker

# Configure persistent storage for Docker
sudo mkdir -p /var/lib/docker
sudo chown vagrant:vagrant /var/lib/docker

# Create shared folder for cluster access
sudo mkdir -p /shared
sudo chown vagrant:vagrant /shared

if [ "$ROLE" = "manager" ]; then
  # Initialize Docker Swarm
  echo "Initializing Docker Swarm..."
  sudo docker swarm init --advertise-addr 192.168.56.10 || true
  
  # Store join token for workers
  echo "Saving worker join token..."
  sudo docker swarm join-token worker -q > /shared/worker-token.txt
  
  # Generate self-signed certificate for Portainer
  echo "Generating Portainer SSL certificate..."
  sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
    -keyout /shared/portainer.key -out /shared/portainer.crt \
    -subj "/C=US/ST=State/L=City/O=Organization/OU=Unit/CN=192.168.56.10"
  
  # Install Portainer with HTTPS
  # echo "Deploying Portainer..."
  # sudo docker volume create portainer_data
  # sudo docker run -d -p 9443:9443 -p 8000:8000 --name portainer \
    # --restart=always \
    # -v /var/run/docker.sock:/var/run/docker.sock \
    # -v portainer_data:/data \
    # -v /shared/portainer.crt:/certs/portainer.crt \
    # -v /shared/portainer.key:/certs/portainer.key \
    # portainer/portainer-ce:latest \
    # --ssl --sslcert /certs/portainer.crt --sslkey /certs/portainer.key


  # Save cluster access details
  echo "Saving cluster access details..."
  echo "Portainer URL: https://192.168.56.10:9443" > /shared/cluster-access.txt
  echo "Prometheus URL: http://192.168.56.10:9090" >> /shared/cluster-access.txt
  echo "Grafana URL: http://192.168.56.10:3000" >> /shared/cluster-access.txt
  echo "Manager IP: 192.168.56.10" >> /shared/cluster-access.txt
  echo "Swarm initialized. Use /shared/worker-token.txt to join workers." >> /shared/cluster-access.txt

  # Deploy a simple service to test the swarm
  #echo "Deploying test-nginx service..."
  #sudo docker service create --name test-nginx --publish 8080:80 --replicas 3 nginx:latest

  # Configure monitoring script and cron job
  echo "Configuring monitoring script..."
  sudo cp /vagrant/monitor-swarm.sh /usr/local/bin/monitor-swarm.sh
  sudo chmod +x /usr/local/bin/monitor-swarm.sh
  echo "*/5 * * * * /usr/local/bin/monitor-swarm.sh" | sudo crontab -
elif [ "$ROLE" = "worker" ]; then
  # Join the swarm as a worker
  echo "Joining worker to Swarm..."
  JOIN_TOKEN=$(cat /shared/worker-token.txt)
  sudo docker swarm join --token $JOIN_TOKEN 192.168.56.10:2377
fi

# Configure Docker logging (limit log size)
echo "Configuring Docker logging..."
sudo mkdir -p /etc/docker
echo '{"log-driver": "json-file", "log-opts": {"max-size": "10m", "max-file": "3"},"metrics-addr": "0.0.0.0:9323", "experimental": true}' | sudo tee /etc/docker/daemon.json
sudo systemctl restart docker