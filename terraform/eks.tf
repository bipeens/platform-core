module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 20.31"

  cluster_name    = local.cluster_name
  cluster_version = var.cluster_version

  cluster_endpoint_public_access       = var.cluster_endpoint_public_access
  cluster_endpoint_public_access_cidrs = var.cluster_endpoint_public_access ? var.cluster_endpoint_public_access_cidrs : null
  cluster_endpoint_private_access      = true

  enable_cluster_creator_admin_permissions = true

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnets

  eks_managed_node_group_defaults = {
    ami_type = var.node_ami_type
  }

  eks_managed_node_groups = {
    core_ondemand = {
      name            = "core-ondemand"
      use_name_prefix = true

      capacity_type  = "ON_DEMAND"
      instance_types = var.ondemand_node_instance_types
      disk_size      = var.ondemand_node_disk_size

      min_size     = var.ondemand_node_min_size
      max_size     = var.ondemand_node_max_size
      desired_size = var.ondemand_node_desired_size

      labels = {
        "platform/node-group" = "core-ondemand"
      }

      tags = merge(local.common_tags, { "k8s.io/cluster-autoscaler/enabled" = "true" })
    }

    workload_spot = {
      name            = "workload-spot"
      use_name_prefix = true

      capacity_type  = "SPOT"
      instance_types = var.spot_node_instance_types
      disk_size      = var.spot_node_disk_size

      min_size     = var.spot_node_min_size
      max_size     = var.spot_node_max_size
      desired_size = var.spot_node_desired_size

      labels = {
        "platform/node-group" = "workload-spot"
        "workload/capacity"   = "spot"
      }

      tags = merge(local.common_tags, { "k8s.io/cluster-autoscaler/enabled" = "true" })
    }
  }

  enable_irsa = true

  tags = local.common_tags
}
