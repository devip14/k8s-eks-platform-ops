# k8s-eks-platform-ops

Terraform + Helm + Kubernetes manifests for an EKS data platform cluster — production-grade VPC, managed node groups with autoscaling, IRSA, Prometheus/Grafana monitoring stack, and RBAC. Minikube-compatible for local development without an AWS account.

## Architecture

```mermaid
graph TB
    subgraph "AWS VPC"
        subgraph "Public Subnets (3 AZs)"
            IGW[Internet Gateway]
            NAT[NAT Gateway]
            ALB[AWS Load Balancer]
        end

        subgraph "Private Subnets (3 AZs)"
            subgraph "EKS Control Plane"
                API[API Server]
            end

            subgraph "Node Group: system (m5.large)"
                NG_SYS[CoreDNS, metrics-server, LBC]
            end

            subgraph "Node Group: data (m5.2xl-4xl, autoscale)"
                NG_DATA[data-platform workloads]
            end

            subgraph "Namespace: monitoring"
                PROM[Prometheus]
                GRAF[Grafana]
                ALERT[Alertmanager]
            end
        end
    end

    IGW --> ALB --> API
    API --> NG_SYS & NG_DATA & PROM
    NAT --> IGW
    NG_SYS & NG_DATA --> NAT
```

## Quick Start (Minikube — No AWS needed)

### Prerequisites
- Docker Desktop
- Homebrew (macOS)

```bash
chmod +x scripts/setup_local.sh
./scripts/setup_local.sh
```

This installs kubectl, minikube, helm, starts a local cluster, applies namespaces + RBAC, and deploys the Prometheus/Grafana monitoring stack.

### Access Grafana
```bash
kubectl port-forward svc/kube-prometheus-stack-grafana 3000:80 -n monitoring
# Open http://localhost:3000 (admin/admin)
```

## Deploy to Real EKS

### Prerequisites
- AWS CLI configured
- Terraform >= 1.5
- kubectl, helm

```bash
cd terraform
terraform init
terraform plan -out=eks.tfplan
terraform apply eks.tfplan

# Configure kubectl
aws eks update-kubeconfig --name data-platform-eks --region us-east-1

# Apply namespaces and RBAC
kubectl apply -f manifests/

# Deploy monitoring stack
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm upgrade --install kube-prometheus-stack prometheus-community/kube-prometheus-stack \
  --namespace monitoring --create-namespace \
  -f helm/monitoring/values.yaml
```

## Structure

| Path | Description |
|------|-------------|
| `terraform/` | EKS cluster, VPC (3-AZ), node groups, IRSA, KMS encryption |
| `terraform/modules/eks/` | EKS control plane, managed node groups, OIDC provider, LBC IRSA role |
| `terraform/modules/vpc/` | VPC, public/private subnets, NAT gateway, route tables |
| `manifests/namespaces/` | Kubernetes namespace definitions with labels |
| `manifests/rbac/` | ClusterRole for platform engineers, namespace-scoped admin role |
| `helm/monitoring/values.yaml` | Prometheus + Grafana + Alertmanager with Slack integration |
| `scripts/setup_local.sh` | One-command Minikube environment setup |

## Node Groups

| Group | Instance Types | Purpose | Autoscale |
|-------|---------------|---------|-----------|
| `system` | m5.large | CoreDNS, metrics-server, LBC | 2–4 nodes |
| `data`   | m5.2xlarge, m5.4xlarge | Data platform workloads | 1–10 nodes |

## CI/CD

GitHub Actions validates on every push:
- `terraform fmt` + `terraform validate` per module
- `kubeval` for Kubernetes manifest schema validation
- Helm chart lint
- `tfsec` security scan on Terraform
- `checkov` on Kubernetes manifests
