#!/usr/bin/env bash
# Creates the k3d cluster, installs Argo CD, and registers the Kafka Application.
# Usage: ./bootstrap.sh [https://github.com/you/your-repo.git]
set -euo pipefail
cd "$(dirname "$0")"

ARGOCD_MANIFEST=https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
REPO_URL="${1:-}"

for t in docker k3d kubectl; do
  command -v "$t" >/dev/null || { echo "missing: $t" >&2; exit 1; }
done
docker info >/dev/null 2>&1 || { echo "Docker daemon not reachable" >&2; exit 1; }

if ! k3d cluster list argo-kafka >/dev/null 2>&1; then
  k3d cluster create --config cluster.yaml
fi
kubectl config use-context k3d-argo-kafka

echo "==> Installing Argo CD"
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -n argocd --server-side --force-conflicts -f "$ARGOCD_MANIFEST"
kubectl -n argocd rollout status deploy/argocd-server --timeout=300s
kubectl -n argocd rollout status deploy/argocd-repo-server --timeout=300s
kubectl -n argocd rollout status statefulset/argocd-application-controller --timeout=300s

echo "==> Registering Kafka application"
if [[ -n "$REPO_URL" ]]; then
  sed "s#repoURL: .*#repoURL: ${REPO_URL}#" argocd/kafka-app.yaml | kubectl apply -f -
elif grep -q YOUR_USER argocd/kafka-app.yaml; then
  echo "Set repoURL in argocd/kafka-app.yaml or pass it as an argument" >&2; exit 1
else
  kubectl apply -f argocd/kafka-app.yaml
fi

PASS=$(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d)
cat <<MSG

Done. Argo CD UI:
  kubectl -n argocd port-forward svc/argocd-server 8080:443
  https://localhost:8080   user: admin   password: ${PASS}

Watch Kafka sync:
  kubectl -n argocd get application kafka -w
  kubectl -n kafka get pods -w
MSG
