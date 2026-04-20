# Deployment guide

This guide walks you from an empty AWS account segment to a running EKS cluster with Argo CD GitOps, using this repository as the source of truth.

## Prerequisites

- **AWS account** with permissions to create VPC, EKS, IAM, KMS, EC2 (node groups), and ELB-related resources.
- **Tools**: [Terraform](https://www.terraform.io/) `>= 1.5`, [AWS CLI v2](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html), `kubectl` aligned with your EKS version.
- **AWS profile**: this repo defaults to profile **`saml`** (`terraform/variables.tf` and `terraform/platform.auto.tfvars`). Run `aws sts get-caller-identity --profile saml` before Terraform.
- **Git remote**: a reachable clone URL (HTTPS or SSH) for **this** repository—Argo CD will read manifests from it after GitOps bootstrap.

## Configuration (before any apply)

1. **Copy and edit platform settings** (primary tunables):

   - File: `terraform/platform.auto.tfvars`
   - Set at least: `region`, `cluster_name`, `aws_profile`, `cluster_version`, node sizes, `cluster_endpoint_public_access` / `cluster_endpoint_public_access_cidrs` if you use a public Kubernetes API, and later `gitops_repository_url` when enabling GitOps.

2. **Optional overrides**: copy `terraform/terraform.tfvars.example` to `terraform.tfvars` for values you do not want in `platform.auto.tfvars`.

3. **Align Git coordinates** used by Kustomize (must match what Terraform passes to the root Argo CD `Application`):

   - `gitops/root/gitops-config.yaml` → `data.repoURL`, `data.revision`
   - `gitops/workloads/environments/dev/gitops-config.yaml` → same values (used for child `Application` replacements)

## Phase 1 — Infrastructure only (VPC + EKS + nodes + IRSA)

Use this when you want the **data plane and control plane** without Argo CD yet (for example, the Kubernetes API is private and your laptop cannot reach it from Terraform).

In `terraform/platform.auto.tfvars`:

```hcl
enable_gitops_bootstrap = false
```

From the repo:

```bash
cd terraform
terraform init
terraform plan
terraform apply
```

**Outputs to save**: `cluster_name`, `vpc_id`, `configure_kubectl`, `demo_irsa_role_arn` (if using IRSA patterns).

**Kubeconfig** (uses your configured profile, default `saml`):

```bash
aws eks update-kubeconfig --region <region> --name <cluster_name> --profile saml
kubectl get nodes
```

If the API is **private only**, run `kubectl` / Terraform Kubernetes operations from a host that can reach the API (VPN, bastion, CI runner in the VPC, etc.). To allow **restricted** public API access from known offices, set `cluster_endpoint_public_access = true` and `cluster_endpoint_public_access_cidrs` in `platform.auto.tfvars` (do **not** use `0.0.0.0/0`; Terraform validation rejects it).

## Phase 2 — GitOps bootstrap (Argo CD + root Application)

When `kubectl` works **from the same environment that will run Terraform** (so the Helm and Kubernetes providers can reach the API):

1. In `terraform/platform.auto.tfvars` set:

   ```hcl
   enable_gitops_bootstrap = true
   gitops_repository_url   = "https://github.com/<org>/<repo>.git"   # or SSH
   gitops_target_revision   = "main"                                  # or a tag
   ```

   Ensure `gitops_apps_path` stays **`gitops/root`** unless you intentionally moved the root bundle.

2. Apply:

   ```bash
   cd terraform
   terraform apply
   ```

This installs the **Argo CD** Helm release and creates the **root `Application`** `platform-gitops-root` (Terraform template under `terraform/manifests/root-application.yaml.tftpl`), which syncs the **App-of-Apps** tree under `gitops/root/`.

3. **Confirm Argo CD**:

   ```bash
   kubectl -n argocd get applications,appprojects
   ```

### Argo CD UI (optional)

```bash
kubectl -n argocd port-forward svc/argocd-server 8080:443
```

Initial admin password:

```bash
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d && echo
```

Open `https://localhost:8080` (accept the self-signed cert in dev).

## Phase 3 — Day-2 changes (GitOps workflow)

After the root application is **Healthy**:

1. **Change cluster or app config in Git** (for example under `gitops/root/`, `gitops/platform/shared/`, or `gitops/workloads/environments/<env>/`).
2. **Commit and push** to the branch in `gitops_target_revision` / `gitops-config` `revision`.
3. Argo CD **auto-sync** (prune + self-heal) reconciles the cluster—no `kubectl apply` required for declarative paths managed by Argo.

**Helm-only** child applications (for example Istio under `gitops/platform/shared/applications/`) use upstream chart `repoURL`s; only Git-sourced `Application`s use the monorepo URL from `gitops-config` + Kustomize replacements.

## Layout reference (where things live)

| Area | Path |
|------|------|
| Terraform | `terraform/` — VPC, EKS, IRSA, optional Argo bootstrap |
| Central TF vars | `terraform/platform.auto.tfvars` |
| Argo root (App-of-Apps) | `gitops/root/` — `AppProject`s + bootstrap `Application`s |
| Platform Helm apps | `gitops/platform/shared/` — Istio, kube-prometheus-stack, etc. |
| Workloads by env | `gitops/workloads/environments/{dev,stage,prod}/` |
| Tenant example | `gitops/platform/tenants/team-demo/` |
| Optional ApplicationSet example | `gitops/examples/applicationset-env-matrix.yaml` (not wired by default) |

## Upgrades

- **EKS version**: bump `cluster_version` in `platform.auto.tfvars`, run `terraform plan` / `apply`, then follow AWS guidance for addons and node AMIs.
- **Helm charts** (Istio, Prometheus, etc.): bump `targetRevision` in the relevant `gitops/platform/shared/applications/*.yaml`, commit, let Argo CD roll forward (review release notes first).

## Troubleshooting

| Symptom | Things to check |
|---------|------------------|
| Terraform cannot reach Kubernetes API | API endpoint public/private, your IP in `cluster_endpoint_public_access_cidrs`, network path, `aws_profile` |
| `ExpiredToken` from AWS | Refresh SSO / STS credentials for profile `saml` |
| Argo CD **OutOfSync** / sync errors on root | `gitops_repository_url` and branch; `gitops/root/gitops-config.yaml` matches; repo reachable from cluster (repo-server egress) |
| `AppProject` permission denied | Destination namespace and `sourceRepos` in `gitops/root/projects/*.yaml` |
| Helm chart version not found | Pin `targetRevision` to a version that exists in the chart repo for your region/air-gapped mirror |

## Security reminders

- Narrow **`sourceRepos`** on each `AppProject` from `*` to your SCM and trusted Helm origins before production.
- Do not commit **secrets**; use AWS Secrets Manager, SSM, or sealed-secrets / external-secrets patterns outside this doc’s scope.
- Restrict **Kubernetes API** exposure (`cluster_endpoint_public_access_cidrs`) to corporate egress, not the whole internet.
