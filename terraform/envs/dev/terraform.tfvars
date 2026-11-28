environment           = "dev"
vpc_cidr              = "10.10.0.0/16"
single_nat_gateway    = true
system_instance_types = ["t3.large"]
admin_cidrs           = ["0.0.0.0/0"] # replace with "<your-ip>/32"
backup_retention_days = 7
