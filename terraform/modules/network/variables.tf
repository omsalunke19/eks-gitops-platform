variable "name" {
  type = string
}

variable "cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "single_nat_gateway" {
  type        = bool
  default     = true
  description = "true for dev (cheaper), false for prod (one NAT per AZ)"
}

variable "tags" {
  type    = map(string)
  default = {}
}
