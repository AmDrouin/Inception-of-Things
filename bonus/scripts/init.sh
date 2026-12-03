#!/bin/bash
set -e

sudo apt-get update
echo "----------------Installation Docker------------"
sudo apt-get install -y docker.io

echo "----------------Lancement Docker et add user group------------"
sudo systemctl reset-failed docker.service 2>/dev/null || true
sudo systemctl enable --now docker.socket docker.service
until sudo docker info >/dev/null 2>&1; do
    sleep 1
done
sudo usermod -aG docker "$USER"

echo "----------------Installation kubectl------------"
curl -LO "https://dl.k8s.io/release/$(curl -Ls https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
chmod +x kubectl
sudo mkdir -p /usr/local/bin
sudo mv kubectl /usr/local/bin/

echo "----------------Installation k3d------------"
curl -s https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh | bash

echo "----------------Ajout /etc/hosts local------------"
grep -q "gitlab.127.0.0.1.nip.io" /etc/hosts || echo "127.0.0.1 gitlab.127.0.0.1.nip.io" | sudo tee -a /etc/hosts > /dev/null

echo "----------------Creation cluster, namespaces et ArgoCD---------"
sg docker -c 'bash -s' << 'EOF'
set -e

echo "----------------Creation cluster----------------"
k3d cluster create adrouinC -a 1 -p "8080:30080@server:0" -p "8888:30888@server:0" -p "80:80@loadbalancer"

echo "----------------Creation namespace----------------"
kubectl create namespace argocd
kubectl create namespace dev
kubectl create namespace gitlab

echo "----------------Installation argoCD----------------"
kubectl apply --server-side --namespace argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

echo "----------------Attente du demarrage d'ArgoCD----------------"
kubectl rollout status deployment/argocd-server -n argocd --timeout=600s

echo "----------------Port Mapping argocd----------------"
kubectl patch svc argocd-server -n argocd -p '{"spec":{"type":"NodePort","ports":[{"name":"https","port":443,"targetPort":8080,"nodePort":30080}]}}'

echo "----------------Installation GitLab----------------"
kubectl create secret generic gitlab-root-pw -n gitlab --from-literal=password='adrouinPWD'
kubectl apply -f ../confs/gitlab.yaml

echo "Attente du demarrage de GitLab (3 a 6 min)..."
until [ "$(curl -s -o /dev/null -w '%{http_code}' http://gitlab.127.0.0.1.nip.io/users/sign_in)" = "200" ]; do
    echo "GitLab pas encore pret, nouvelle tentative dans 15s..."
    sleep 15
done

echo "----------------Deployment argocd----------------"
kubectl apply -f ../confs/argocd-app.yaml -n argocd

echo "----------------Get argocd admin password----------------"
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d; echo
EOF

echo "----------------Gitlab init repo----------------"
TMP_DIR=$(mktemp -d)
cp ../confs/will-app.yaml "$TMP_DIR/"

git -C "$TMP_DIR" init -b main
git -C "$TMP_DIR" add will-app.yaml
git -C "$TMP_DIR" -c user.name="root" -c user.email="root@example.com" commit -m "init"
git -C "$TMP_DIR" push -f "http://root:adrouinPWD@gitlab.127.0.0.1.nip.io/root/iot-app.git" main

rm -rf "$TMP_DIR"
kubectl exec -n gitlab deploy/gitlab -- gitlab-rails runner "Project.find_by_full_path('root/iot-app').update!(visibility_level: Gitlab::VisibilityLevel::PUBLIC)"