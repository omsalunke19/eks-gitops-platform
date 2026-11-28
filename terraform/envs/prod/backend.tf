# Bucket created by terraform/bootstrap. use_lockfile enables S3-native state locking.
terraform {
  backend "s3" {
    key          = "eks-gitops-platform/prod/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
    # bucket is passed at init time: terraform init -backend-config="bucket=<your-state-bucket>"
  }
}
