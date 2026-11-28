# One environment = one network, one EKS cluster, its edge (CloudFront + WAF), its backup bucket,
# its ECR repository and the GitHub OIDC roles CI uses. dev and prod share this file; only
# terraform.tfvars and backend.tf differ.
locals {
  name = "${var.project}-${var.environment}"
  tags = {
    Project     = var.project
    Environment = var.environment
    ManagedBy   = "terraform"
    Repository  = "github.com/${var.github_repository}"
  }
}

provider "aws" {
  region = var.region
  default_tags {
    tags = local.tags
  }
}

# CloudFront-scoped WAF ACLs must live in us-east-1.
provider "aws" {
  alias  = "us_east_1"
  region = "us-east-1"
  default_tags {
    tags = local.tags
  }
}

module "network" {
  source             = "../../modules/network"
  name               = local.name
  cidr               = var.vpc_cidr
  single_nat_gateway = var.single_nat_gateway
  tags               = local.tags
}

module "eks" {
  source                       = "../../modules/eks"
  name                         = local.name
  kubernetes_version           = var.kubernetes_version
  vpc_id                       = module.network.vpc_id
  private_subnets              = module.network.private_subnets
  intra_subnets                = module.network.intra_subnets
  system_instance_types        = var.system_instance_types
  endpoint_public_access_cidrs = var.admin_cidrs
  tags                         = local.tags
}

module "edge" {
  source = "../../modules/edge"
  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
  }
  name                   = local.name
  vpc_id                 = module.network.vpc_id
  node_security_group_id = module.eks.node_security_group_id
  origin_domain_name     = var.origin_domain_name
  aliases                = var.aliases
  acm_certificate_arn    = var.acm_certificate_arn
  tags                   = local.tags
}

module "backup" {
  source         = "../../modules/backup"
  name           = local.name
  cluster_name   = module.eks.cluster_name
  retention_days = var.backup_retention_days
  force_destroy  = var.environment == "dev"
  tags           = local.tags
}

resource "aws_ecr_repository" "demo_api" {
  name                 = "${local.name}/demo-api"
  image_tag_mutability = "IMMUTABLE"
  force_delete         = var.environment == "dev"

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "KMS"
  }
}

resource "aws_ecr_lifecycle_policy" "demo_api" {
  repository = aws_ecr_repository.demo_api.name
  policy = jsonencode({
    rules = [{
      rulePriority = 1
      description  = "Keep the last 30 images"
      selection = {
        tagStatus   = "any"
        countType   = "imageCountMoreThan"
        countNumber = 30
      }
      action = { type = "expire" }
    }]
  })
}

module "github_oidc" {
  source               = "../../modules/github-oidc"
  name                 = local.name
  create_oidc_provider = var.create_github_oidc_provider
  roles = {
    # Builds and pushes images from main only.
    ecr-push = {
      subjects    = ["repo:${var.github_repository}:ref:refs/heads/main"]
      policy_arns = ["arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryPowerUser"]
    }
    # Read-only plans on pull requests and the nightly drift check.
    terraform-plan = {
      subjects    = ["repo:${var.github_repository}:pull_request", "repo:${var.github_repository}:ref:refs/heads/main"]
      policy_arns = ["arn:aws:iam::aws:policy/ReadOnlyAccess"]
    }
    # Applies only from the protected GitHub environment that matches this stack.
    terraform-apply = {
      subjects    = ["repo:${var.github_repository}:environment:${var.environment}"]
      policy_arns = ["arn:aws:iam::aws:policy/AdministratorAccess"]
    }
  }
  tags = local.tags
}
