variable "name" {
  type = string
}

variable "create_oidc_provider" {
  type        = bool
  default     = true
  description = "Only one GitHub OIDC provider can exist per AWS account; set false in the second environment"
}

variable "roles" {
  description = "Role name => allowed token subjects and attached policies"
  type = map(object({
    subjects    = list(string)
    policy_arns = list(string)
  }))
}

variable "tags" {
  type    = map(string)
  default = {}
}
