#!/bin/bash
set +e

run_step() {
    local label="$1"
    shift
    echo "----------------${label}----------------"
    if ! "$@"; then
        echo "[WARN] Échec sur : ${label} — passage à la suite." >&2
    fi
}

run_step "Suppression deployment & ressources ArgoCD" \
    bash -c 'kubectl delete -f ./confs/argocd-app.yaml -n argocd --ignore-not-found=true >/dev/null 2>&1 && kubectl delete --server-side --namespace argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml --ignore-not-found=true >/dev/null 2>&1'

run_step "Suppression namespaces" \
    bash -c 'kubectl delete namespace dev argocd --ignore-not-found=true >/dev/null 2>&1'

run_step "Suppression cluster k3d" \
    k3d cluster delete adrouinC

run_step "Désinstallation k3d" \
    sudo rm -f /usr/local/bin/k3d

run_step "Désinstallation kubectl" \
    sudo rm -f /usr/local/bin/kubectl
    sudo pacman -Rns --noconfirm kubectl

run_step "Arrêt Docker et retrait du groupe user" \
    bash -c 'sudo systemctl disable --now docker.service docker.socket >/dev/null 2>&1; sudo gpasswd -d "$USER" docker >/dev/null 2>&1'

run_step "Désinstallation Docker" \
    sudo pacman -Rns --noconfirm docker