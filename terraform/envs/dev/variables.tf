variable "project" {
  type    = string
  default = "gitops"
}

variable "environment" {
  type = string
  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "environment must be dev or prod"
  }
}

variable "region" {
  type    = string
  default = "us-east-1"
}

variable "github_repository" {
  type        = string
  default     = "omsalunke19/eks-gitops-platform"
  description = "owner/repo allowed to assume the CI roles"
}

variable "vpc_cidr" {
  type = string
}

variable "single_nat_gateway" {
  type = bool
}

variable "kubernetes_version" {
  type    = string
  default = "1.34"
}

variable "system_instance_types" {
  type = list(string)
}

variable "admin_cidrs" {
  type        = list(string)
  description = "CIDRs allowed to reach the EKS API endpoint (your IP /32)"
}

variable "origin_domain_name" {
  type    = string
  default = ""
}

variable "aliases" {
  type    = list(string)
  default = []
}

variable "acm_certificate_arn" {
  type    = string
  default = null
}

variable "backup_retention_days" {
  type = number
}

variable "create_github_oidc_provider" {
  type    = bool
  default = true
}
