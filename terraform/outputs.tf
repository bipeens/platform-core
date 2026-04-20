output "cluster_name" {
  description = "EKS cluster name for kubectl/aws eks update-kubeconfig."
  value       = module.eks.cluster_name
}

output "cluster_endpoint" {
  description = "Kubernetes API endpoint (private by default)."
  value       = module.eks.cluster_endpoint
}

output "vpc_id" {
  description = "VPC ID hosting the cluster."
  value       = module.vpc.vpc_id
}

output "configure_kubectl" {
  description = "Example command to merge kubeconfig for operators."
  value       = "aws eks update-kubeconfig --region ${var.region} --name ${module.eks.cluster_name} --profile ${var.aws_profile}"
}

output "argocd_namespace" {
  description = "Namespace where Argo CD runs (null when enable_gitops_bootstrap is false)."
  value       = var.enable_gitops_bootstrap ? helm_release.argocd[0].namespace : null
}

output "argocd_initial_access" {
  description = "Port-forward Argo CD UI from a host with cluster access, then retrieve the initial admin secret."
  value       = var.enable_gitops_bootstrap ? "kubectl -n argocd port-forward svc/argocd-server 8080:443" : null
}

output "demo_irsa_role_arn" {
  description = "IAM role ARN assumed by service account team-demo/demo-app (annotate SA with eks.amazonaws.com/role-arn)."
  value       = module.irsa_demo_app.iam_role_arn
}

output "gitops_push_workflow" {
  description = "After the root Application is synced, merge changes under gitops/ to main; Argo CD will reconcile automatically."
  value       = var.enable_gitops_bootstrap ? "Push to ${var.gitops_target_revision} on ${var.gitops_repository_url}; path ${var.gitops_apps_path} is watched by Application platform-gitops-root." : "Set enable_gitops_bootstrap = true (and gitops_repository_url) after the Kubernetes API is reachable from Terraform, then apply again to install Argo CD."
}
