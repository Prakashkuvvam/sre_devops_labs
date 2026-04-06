# Backend configuration for storing Terraform state in S3
# This allows team collaboration and state locking

terraform {
  backend "s3" {
    bucket         = "devops-lab-terraform-state-2026"  # Change this! 
    key            = "dev/terraform.tfstate"
    region         = "us-east-1"
    encrypt        = true
    dynamodb_table = "terraform-state-lock"  # For state locking
  }
}

# Note: You need to create the S3 bucket manually first time
# Or comment out this file initially and uncomment after bucket creation
