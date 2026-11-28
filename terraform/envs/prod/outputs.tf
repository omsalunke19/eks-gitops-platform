output "cluster_name" {
  value = module.eks.cluster_name
}

output "configure_kubectl" {
  value = "aws eks update-kubeconfig --region ${var.region} --name ${module.eks.cluster_name}"
}

output "ecr_repository_url" {
  value = aws_ecr_repository.demo_api.repository_url
}

output "alb_security_group_id" {
  value = module.edge.alb_security_group_id
}

output "cloudfront_domain_name" {
  value = module.edge.cloudfront_domain_name
}

output "velero_bucket" {
  value = module.backup.bucket
}

output "karpenter_queue_name" {
  value = module.eks.karpenter_queue_name
}

output "github_role_arns" {
  value = module.github_oidc.role_arns
}
