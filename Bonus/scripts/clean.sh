#!/bin/bash
set +e

echo "----------------Suppression des clusters k3d----------------"
k3d cluster delete adrouinC 2>/dev/null || true
k3d cluster delete --all 2>/dev/null || true

echo "----------------Nettoyage complet Docker----------------"
sudo docker stop $(sudo docker ps -aq) 2>/dev/null || true
sudo docker rm -f $(sudo docker ps -aq) 2>/dev/null || true
sudo docker system prune -a --volumes -f 2>/dev/null || true

echo "----------------Arret et desinstallation Docker----------------"
sudo systemctl stop docker.service docker.socket containerd.service 2>/dev/null || true
sudo systemctl disable docker.service docker.socket containerd.service 2>/dev/null || true
sudo apt-get purge -y docker.io docker-ce docker-ce-cli containerd.io 2>/dev/null || true
sudo apt-get autoremove -y 2>/dev/null || true
sudo apt-get clean 2>/dev/null || true
sudo gpasswd -d "$USER" docker 2>/dev/null || true

echo "----------------Suppression binaires kubectl et k3d----------------"
sudo rm -f /usr/local/bin/kubectl /usr/local/bin/k3d 2>/dev/null || true

echo "----------------Suppression des configs et caches (k3d, k3s, docker, kube)----------------"
rm -rf ~/.kube ~/.k3d ~/.config/k3d 2>/dev/null || true
sudo rm -rf /var/lib/docker /var/lib/containerd /etc/docker 2>/dev/null || true
sudo rm -rf /etc/rancher /var/lib/rancher /var/lib/kubelet /etc/cni /opt/cni 2>/dev/null || true
sudo sed -i '/gitlab.127.0.0.1.nip.io/d' /etc/hosts 2>/dev/null || true

echo "----------------Vidage du cache memoire Linux----------------"
sync 2>/dev/null || true
echo 3 | sudo tee /proc/sys/vm/drop_caches >/dev/null 2>&1 || true

echo "Nettoyage termine."