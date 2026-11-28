variable "name" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "node_security_group_id" {
  type = string
}

variable "origin_domain_name" {
  type        = string
  default     = ""
  description = "ALB hostname from `kubectl get gateway -n gateway`. Empty on the first apply; set it after Argo CD has created the Gateway."
}

variable "aliases" {
  type    = list(string)
  default = []
}

variable "acm_certificate_arn" {
  type        = string
  default     = null
  description = "ACM certificate in us-east-1 for the aliases"
}

variable "rate_limit_per_5min" {
  type    = number
  default = 2000
}

variable "tags" {
  type    = map(string)
  default = {}
}

variable "log_kms_key_arn" {
  type        = string
  default     = null
  description = "Optional KMS key for the WAF log group"
}
