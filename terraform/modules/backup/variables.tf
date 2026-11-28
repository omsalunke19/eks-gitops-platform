variable "name" {
  type = string
}

variable "cluster_name" {
  type = string
}

variable "retention_days" {
  type    = number
  default = 30
}

variable "force_destroy" {
  type    = bool
  default = false
}

variable "tags" {
  type    = map(string)
  default = {}
}
