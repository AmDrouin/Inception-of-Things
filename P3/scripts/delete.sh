#!/bin/bash

TARGET_USER="${SUDO_USER:-$USER}"
TARGET_HOME=$(getent passwd "$TARGET_USER" | cut -d: -f6)
TARGET_HOME="${TARGET_HOME:-$HOME}"

echo "----------------Arret des services Docker------------"
sudo systemctl stop docker.service docker.socket 2>/dev/null || true
sudo systemctl disable docker.service docker.socket 2>/dev/null || true
sudo pkill -f dockerd 2>/dev/null || true
sudo pkill -f containerd 2>/dev/null || true

echo "----------------Suppression des clusters k3d------------"
if command -v k3d >/dev/null 2>&1; then
    KUBECONFIG="$TARGET_HOME/.kube/config" k3d cluster delete adrouinC 2>/dev/null || true
    KUBECONFIG="$TARGET_HOME/.kube/config" k3d cluster delete --all 2>/dev/null || true
fi

echo "----------------Suppression des donnees et caches Docker / k3d / Helm------------"
sudo rm -rf /var/lib/docker /var/lib/containerd /etc/docker
rm -rf "$TARGET_HOME/.kube" "$TARGET_HOME/.docker" "$TARGET_HOME/.cache/k3d" "$TARGET_HOME/.config/k3d" \
       "$TARGET_HOME/.cache/helm" "$TARGET_HOME/.config/helm" "$TARGET_HOME/.local/share/helm"
sudo rm -rf /root/.kube /root/.docker /root/.cache/helm /root/.config/helm /root/.local/share/helm
sudo pacman -Rns --noconfirm docker
sudo rm -rf /var/lib/docker /var/lib/containerd /etc/docker /run/docker.sock /run/docker

echo "----------------Suppression des binaires et paquets------------"
sudo rm -f /usr/local/bin/kubectl /usr/local/bin/k3d
sudo pacman -Rns --noconfirm docker helm git 2>/dev/null || true
sudo pacman -Scc --noconfirm 2>/dev/null || true

echo "----------------Retrait du groupe docker------------"
if id -nG "$TARGET_USER" 2>/dev/null | grep -qw "docker"; then
    sudo gpasswd -d "$TARGET_USER" docker 2>/dev/null || true
fi

echo "----------------Nettoyage termine----------------"