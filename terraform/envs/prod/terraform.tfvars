environment                 = "prod"
vpc_cidr                    = "10.20.0.0/16"
single_nat_gateway          = false
system_instance_types       = ["m6i.large"]
admin_cidrs                 = ["0.0.0.0/0"] # replace with "<your-ip>/32"
backup_retention_days       = 30
create_github_oidc_provider = false # the account-wide provider is created by dev
