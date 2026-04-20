resource "helm_release" "argocd" {
  count = var.enable_gitops_bootstrap ? 1 : 0

  name             = "argocd"
  namespace        = "argocd"
  create_namespace = true

  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argo-cd"
  version    = var.argocd_chart_version

  wait    = true
  timeout = 600

  values = [
    yamlencode({
      global = {
        domain = "argocd.local"
      }
      configs = {
        params = {
          "server.insecure" = false
        }
      }
      applicationSet = {
        enabled = true
      }
      server = {
        extraArgs = ["--rootpath=/"]
        resources = {
          limits   = { cpu = "500m", memory = "512Mi" }
          requests = { cpu = "100m", memory = "256Mi" }
        }
      }
      controller = {
        resources = {
          limits   = { cpu = "1", memory = "1Gi" }
          requests = { cpu = "250m", memory = "512Mi" }
        }
      }
      repoServer = {
        resources = {
          limits   = { cpu = "1", memory = "1Gi" }
          requests = { cpu = "250m", memory = "512Mi" }
        }
      }
    })
  ]

  depends_on = [module.eks]
}

resource "kubernetes_manifest" "argocd_root_application" {
  count = var.enable_gitops_bootstrap ? 1 : 0

  manifest = yamldecode(templatefile("${path.module}/manifests/root-application.yaml.tftpl", {
    repo_url    = var.gitops_repository_url
    revision    = var.gitops_target_revision
    apps_path   = var.gitops_apps_path
    environment = var.environment
  }))

  depends_on = [helm_release.argocd]
}
