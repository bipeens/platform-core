locals {
  cluster_name = var.cluster_name
  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    Cluster     = var.cluster_name
    ManagedBy   = "terraform"
  }
}
