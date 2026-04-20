variable "region" {
  type        = string
  description = "AWS region for the platform."
  default     = "us-west-2"
}

variable "aws_profile" {
  type        = string
  description = "Named AWS CLI profile for Terraform and EKS token exec (e.g. SAML-based SSO)."
  default     = "saml"
}

variable "cluster_name" {
  type        = string
  description = "EKS cluster name (AWS resource name)."
  default     = "bs-eks-platform-01"
}

variable "project_name" {
  type        = string
  description = "Short name prefix for resource tagging."
  default     = "idp"
}

variable "environment" {
  type        = string
  description = "Environment label (e.g. prod, staging)."
  default     = "prod"
}

variable "az_count" {
  type        = number
  description = "Number of availability zones (subnets). Must fit CIDR layout (2–7 for current /16 + /20 split)."
  default     = 3

  validation {
    condition     = var.az_count >= 2 && var.az_count <= 7
    error_message = "az_count must be between 2 and 7."
  }
}

variable "vpc_cidr" {
  type        = string
  description = "IPv4 CIDR for the VPC."
  default     = "10.20.0.0/16"
}

variable "single_nat_gateway" {
  type        = bool
  description = "If true, one NAT gateway shared across AZs (lower cost). If false, one NAT per AZ (higher availability)."
  default     = false
}

variable "cluster_version" {
  type        = string
  description = "EKS control plane Kubernetes `<major>.<minor>` (e.g. 1.34). Bump this and `terraform apply` to upgrade; align node AMIs after AWS supports the version in your region."
  default     = "1.34"
}

variable "node_ami_type" {
  type        = string
  description = "EKS managed node group AMI type (e.g. AL2023_x86_64_STANDARD, BOTTLEROCKET_x86_64)."
  default     = "AL2023_x86_64_STANDARD"
}

variable "ondemand_node_min_size" {
  type        = number
  description = "Minimum size for the on-demand managed node group."
  default     = 1
}

variable "ondemand_node_max_size" {
  type        = number
  description = "Maximum size for the on-demand managed node group."
  default     = 6
}

variable "ondemand_node_desired_size" {
  type        = number
  description = "Desired size for the on-demand managed node group."
  default     = 2
}

variable "ondemand_node_instance_types" {
  type        = list(string)
  description = "Instance types for the on-demand node group (first match wins at launch)."
  default     = ["m6i.large"]
}

variable "ondemand_node_disk_size" {
  type        = number
  description = "Root volume size (GiB) for on-demand nodes."
  default     = 100
}

variable "spot_node_min_size" {
  type        = number
  description = "Minimum size for the spot managed node group."
  default     = 0
}

variable "spot_node_max_size" {
  type        = number
  description = "Maximum size for the spot managed node group."
  default     = 20
}

variable "spot_node_desired_size" {
  type        = number
  description = "Desired size for the spot managed node group."
  default     = 1
}

variable "spot_node_instance_types" {
  type        = list(string)
  description = "Instance types for the spot node group."
  default     = ["m6i.large", "m5.large", "c6i.large"]
}

variable "spot_node_disk_size" {
  type        = number
  description = "Root volume size (GiB) for spot nodes."
  default     = 100
}

variable "enable_gitops_bootstrap" {
  type        = bool
  description = "When true, installs Argo CD (Helm) and applies the root Application (requires Terraform runner network access to the Kubernetes API). When false, only VPC + EKS + node groups + IRSA are managed — use this to bring a basic cluster up first."
  default     = false
}

variable "cluster_endpoint_public_access" {
  type        = bool
  description = "When true, exposes the EKS Kubernetes API over the internet but only to cluster_endpoint_public_access_cidrs (AWS-enforced allow list). When false, the API is reachable only from the VPC (private endpoint remains on)."
  default     = false
}

variable "cluster_endpoint_public_access_cidrs" {
  type        = list(string)
  description = "Allow-listed IPv4 CIDRs for the public Kubernetes API endpoint. Required when cluster_endpoint_public_access is true; must not include 0.0.0.0/0. Edit in platform.auto.tfvars."
  default     = []

  validation {
    condition     = !contains(var.cluster_endpoint_public_access_cidrs, "0.0.0.0/0")
    error_message = "0.0.0.0/0 is not allowed for the Kubernetes API allow list."
  }

  validation {
    condition = !var.cluster_endpoint_public_access || (
      length(var.cluster_endpoint_public_access_cidrs) > 0
    )
    error_message = "When the public Kubernetes API is enabled, set cluster_endpoint_public_access_cidrs to at least one corporate CIDR."
  }
}

variable "gitops_repository_url" {
  type        = string
  description = "Clone URL of this Git repository (HTTPS or SSH) for Argo CD to watch. Required when enable_gitops_bootstrap is true."
  default     = ""

  validation {
    condition     = !var.enable_gitops_bootstrap || length(var.gitops_repository_url) > 4
    error_message = "When enable_gitops_bootstrap is true, set gitops_repository_url to your Git remote."
  }
}

variable "gitops_target_revision" {
  type        = string
  description = "Branch, tag, or commit Argo CD should sync (e.g. main)."
  default     = "main"
}

variable "gitops_apps_path" {
  type        = string
  description = "Repository path for the Argo CD root (App-of-Apps) Kustomize bundle."
  default     = "gitops/root"
}

variable "argocd_chart_version" {
  type        = string
  description = "Argo CD Helm chart version (argo-cd chart)."
  default     = "7.7.16"
}
