#!/usr/bin/env bash
# Sets up local Kubernetes environment using Minikube for development/testing.
# Installs: minikube, kubectl, helm, and deploys the monitoring stack.
set -euo pipefail

log() { echo "[$(date '+%H:%M:%S')] $*"; }
die() { log "ERROR: $*"; exit 1; }

check_prerequisites() {
  for cmd in brew curl; do
    command -v "$cmd" &>/dev/null || die "Required: $cmd"
  done
}

install_tools() {
  log "Installing kubectl, minikube, helm..."
  brew install kubectl minikube helm 2>/dev/null || true
}

start_minikube() {
  log "Starting Minikube cluster (4 CPUs, 8GB RAM)..."
  minikube start \
    --cpus=4 \
    --memory=8192 \
    --driver=docker \
    --kubernetes-version=v1.29.0 \
    --addons=metrics-server,ingress

  kubectl config use-context minikube
  log "Minikube started. Context: $(kubectl config current-context)"
}

create_namespaces() {
  log "Creating namespaces..."
  kubectl apply -f manifests/namespaces/namespaces.yaml
}

apply_rbac() {
  log "Applying RBAC..."
  kubectl apply -f manifests/rbac/
}

install_monitoring() {
  log "Installing Prometheus + Grafana stack..."
  helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
  helm repo update

  helm upgrade --install kube-prometheus-stack \
    prometheus-community/kube-prometheus-stack \
    --namespace monitoring \
    --create-namespace \
    --values helm/monitoring/values.yaml \
    --set grafana.adminPassword=admin \
    --wait \
    --timeout 5m
}

print_access_info() {
  log "=== Setup Complete ==="
  echo ""
  echo "Access Grafana:"
  echo "  kubectl port-forward svc/kube-prometheus-stack-grafana 3000:80 -n monitoring"
  echo "  Open: http://localhost:3000 (admin/admin)"
  echo ""
  echo "Access Prometheus:"
  echo "  kubectl port-forward svc/kube-prometheus-stack-prometheus 9090:9090 -n monitoring"
  echo "  Open: http://localhost:9090"
  echo ""
  echo "Cluster info:"
  kubectl cluster-info
  kubectl get nodes
}

main() {
  check_prerequisites
  install_tools
  start_minikube
  create_namespaces
  apply_rbac
  install_monitoring
  print_access_info
}

main "$@"
