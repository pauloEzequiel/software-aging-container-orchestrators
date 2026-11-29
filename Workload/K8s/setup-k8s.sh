#!/bin/bash

set -x  # Enable verbose mode for debugging

ROLE=$1

# Update system and install prerequisites
sudo apt-get update -y
sudo apt install -y curl apt-transport-https ca-certificates software-properties-common openssl cron

# Adicionar repositório do Docker
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu jammy stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

# Instalar Docker
sudo apt-get update -y
sudo apt-get install -y docker-ce docker-ce-cli containerd.io
# Configurar Docker para usar systemd como cgroup driver
sudo tee /etc/docker/daemon.json <<EOF
{
  "exec-opts": ["native.cgroupdriver=systemd"]
}
EOF

sudo systemctl restart docker
sudo systemctl enable docker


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

# Configure Docker logging (limit log size)
sudo mkdir -p /etc/docker
echo '{"log-driver": "json-file", "log-opts": {"max-size": "10m", "max-file": "3"},"metrics-addr": "0.0.0.0:9323", "experimental": true}' | sudo tee /etc/docker/daemon.json
sudo systemctl restart docker

# Install Kubernetes components
sudo mkdir -p /etc/apt/keyrings
curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.29/deb/Release.key | sudo gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.29/deb/ /" | sudo tee /etc/apt/sources.list.d/kubernetes.list
sudo apt-get update
sudo apt-get install -y kubelet kubeadm kubectl
sudo apt-mark hold kubelet kubeadm kubectl

# Desativar swap
sudo swapoff -a
sudo sed -i '/ swap / s/^\(.*\)$/#\1/g' /etc/fstab  # Desativar permanentemente

# Configurar sysctl
sudo tee /etc/sysctl.d/kubernetes.conf <<EOF
net.bridge.bridge-nf-call-ip6tables = 1
net.bridge.bridge-nf-call-iptables = 1
EOF
sudo sysctl --system

# Carregar módulos do kernel
sudo modprobe overlay
sudo modprobe br_netfilter

sudo mkdir -p /etc/containerd
sudo containerd config default | sudo tee /etc/containerd/config.toml

sudo sed -i 's/SystemdCgroup = false/SystemdCgroup = true/g' /etc/containerd/config.toml
sudo systemctl restart containerd
sudo systemctl restart kubelet

if [ "$ROLE" = "manager" ]; then
  # Initialize Kubernetes cluster
  echo "Initializing Kubernetes cluster..."
  sudo kubeadm reset -f  # Limpa configurações anteriores
  sudo kubeadm init --apiserver-advertise-address=192.168.56.10 --pod-network-cidr=10.244.0.0/16  > /shared/worker-token.txt


  # Set up kubeconfig for vagrant user
  echo "Setting up kubeconfig..."
  mkdir -p /home/vagrant/.kube
  sudo cp -i /etc/kubernetes/admin.conf /home/vagrant/.kube/config
  sudo chown vagrant:vagrant /home/vagrant/.kube/config

  # Save join command for workers
  echo "Saving worker join command..."
  sudo kubeadm token create --print-join-command > /shared/worker-join.sh
  chmod +x /shared/worker-join.sh

  # Install calico CNI
  #echo "Installing CALICO CNI..."
  kubectl apply -f https://raw.githubusercontent.com/projectcalico/calico/v3.26.1/manifests/calico.yaml

  # Generate self-signed certificate for dashboard
  echo "Generating Kubernetes Dashboard SSL certificate..."
  sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
    -keyout /shared/dashboard.key -out /shared/dashboard.crt \
    -subj "/C=US/ST=State/L=City/O=Organization/OU=Unit/CN=192.168.56.10"

  # Deploy Kubernetes Dashboard
  echo "Deploying Kubernetes Dashboard..."
  kubectl apply -f https://raw.githubusercontent.com/kubernetes/dashboard/v2.7.0/aio/deploy/recommended.yaml
  kubectl -n kubernetes-dashboard patch service kubernetes-dashboard --type='json' -p='[{"op": "replace", "path": "/spec/type", "value": "NodePort"}]'
  kubectl -n kubernetes-dashboard patch service kubernetes-dashboard --type='json' -p='[{"op": "replace", "path": "/spec/ports/0/port", "value": 8443}, {"op": "replace", "path": "/spec/ports/0/nodePort", "value": 30443}]'

  # Create admin user for dashboard
  echo "Creating admin user for dashboard..."
  cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: ServiceAccount
metadata:
  name: admin-user
  namespace: kubernetes-dashboard
EOF

cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: admin-user
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: ClusterRole
  name: cluster-admin
subjects:
- kind: ServiceAccount
  name: admin-user
  namespace: kubernetes-dashboard
EOF


  # Save cluster access details
  echo "Saving cluster access details..."
  echo "Kubernetes Dashboard URL: https://192.168.56.10:30443" > /shared/cluster-access.txt
  echo "Control Plane IP: 192.168.56.10" >> /shared/cluster-access.txt
  echo "Cluster initialized. Use /shared/worker-join.sh to join workers." >> /shared/cluster-access.txt
  sudo -u vagrant kubectl -n kubernetes-dashboard describe secret $(kubectl -n kubernetes-dashboard get secret | grep admin-user | awk '{print $1}') >> /shared/cluster-access.txt

  # Deploy a simple Nginx pod to test the cluster
#   echo "Deploying test-nginx pod..."
#   cat <<EOF | sudo -u vagrant kubectl apply -f -
# apiVersion: apps/v1
# kind: Deployment
# metadata:
#   name: test-nginx
# spec:
#   replicas: 3
#   selector:
#     matchLabels:
#       app: nginx
#   template:
#     metadata:
#       labels:
#         app: nginx
#     spec:
#       containers:
#       - name: nginx
#         image: nginx:latest
#         ports:
#         - containerPort: 80
# ---
# apiVersion: v1
# kind: Service
# metadata:
#   name: test-nginx
# spec:
#   selector:
#     app: nginx
#   ports:
#   - protocol: TCP
#     port: 80
#     targetPort: 80
#     nodePort: 30080
#   type: NodePort
# EOF

#   # Configure monitoring script and cron job
#   echo "Configuring monitoring script..."
#   sudo cp /vagrant/monitor-k8s.sh /usr/local/bin/monitor-k8s.sh
#   sudo chmod +x /usr/local/bin/monitor-k8s.sh
#   echo "*/5 * * * * /usr/local/bin/monitor-k8s.sh" | sudo crontab -
elif [ "$ROLE" = "worker" ]; then
  # Join the cluster as a worker
  echo "Joining worker to Kubernetes cluster..."
  sudo /shared/worker-join.sh
fi
