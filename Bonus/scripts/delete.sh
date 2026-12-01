#!/bin/bash

echo "----------------Suppression Gitlab et namespace------------"
helm uninstall gitlab -n gitlab 2>/dev/null || true
kubectl delete namespace gitlab --ignore-not-found=true --wait=false 2>/dev/null || true

echo "----------------Suppression application et namespaces------------"
kubectl delete -f ./confs/argocd-app.yaml -n argocd --ignore-not-found=true 2>/dev/null || true
kubectl delete namespace argocd --ignore-not-found=true --wait=false 2>/dev/null || true
kubectl delete namespace dev --ignore-not-found=true --wait=false 2>/dev/null || true
kubectl delete namespace gitlab --ignore-not-found=true --wait=false 2>/dev/null || true

echo "----------------Suppression cluster k3d------------"
k3d cluster delete adrouinC 2>/dev/null || true
k3d cluster delete --all 2>/dev/null || true

echo "----------------Nettoyage Docker (containers, images, volumes, cache)------------"
sudo systemctl start docker.socket docker.service 2>/dev/null || true
sudo docker stop $(sudo docker ps -aq) 2>/dev/null || true
sudo docker system prune -af --volumes 2>/dev/null || true
sudo systemctl stop docker.service docker.socket 2>/dev/null || true
sudo systemctl disable docker.service docker.socket 2>/dev/null || true
sudo rm -rf /var/lib/docker /etc/docker ~/.docker 2>/dev/null || true

echo "----------------Suppression Helm, k3d et kubectl------------"
sudo rm -f /usr/local/bin/helm /usr/local/bin/k3d /usr/local/bin/kubectl get_helm.sh 2>/dev/null || true
rm -rf ~/.kube ~/.k3d ~/.config/helm ~/.local/share/helm ~/.cache/helm 2>/dev/null || true

echo "----------------Suppression package docker et dependances orphelines------------"
sudo pacman -Rns --noconfirm docker containerd runc libpathrs 2>/dev/null || true

echo "----------------Nettoyage des caches------------"
sudo paccache -rk0 2>/dev/null || sudo pacman -Scc --noconfirm 2>/dev/null || true
rm -rf ~/.cache/* /tmp/k3d-* 2>/dev/null || true

echo "----------------Retrait utilisateur du groupe docker------------"
sudo gpasswd -d "$USER" docker 2>/dev/null || true

echo "----------------Cleanup termine------------"
which helm kubectl k3d docker