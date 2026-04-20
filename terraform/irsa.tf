data "aws_iam_policy_document" "demo_app_irsa" {
  statement {
    sid    = "AllowStsGetCallerIdentity"
    effect = "Allow"
    actions = [
      "sts:GetCallerIdentity",
    ]
    resources = ["*"]
  }
}

resource "aws_iam_policy" "demo_app_irsa" {
  name_prefix = "${local.cluster_name}-demo-"
  description = "Minimal permissions for IRSA demo workload (identity check only)."
  policy      = data.aws_iam_policy_document.demo_app_irsa.json

  tags = local.common_tags
}

module "irsa_demo_app" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
  version = "~> 5.39"

  role_name = "${local.cluster_name}-demo-app"

  role_policy_arns = {
    demo = aws_iam_policy.demo_app_irsa.arn
  }

  oidc_providers = {
    main = {
      provider_arn               = module.eks.oidc_provider_arn
      namespace_service_accounts = ["team-demo:demo-app"]
    }
  }

  tags = local.common_tags
}
