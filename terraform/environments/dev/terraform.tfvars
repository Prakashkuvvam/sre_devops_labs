# Customize these values for your setup

aws_region     = "us-east-1"
project_name   = "devops-lab"
environment    = "dev"

# Network Configuration
vpc_cidr           = "10.0.0.0/16"
public_subnet_cidr = "10.0.1.0/24"

# Instance Types (adjust based on your budget)
app_instance_type        = "t2.medium"   # ~$15/month
monitoring_instance_type = "t3.medium"  # ~$30/month

# Security - IMPORTANT: Change this to your IP!
# Get your IP: curl ifconfig.me
allowed_ssh_cidr = ["0.0.0.0/0"]  # Replace with ["YOUR_IP/32"]

# Tags
common_tags = {
  Project   = "DevOps Monitoring Lab"
  ManagedBy = "Terraform"
  Owner     = "K Sai Prakash"
  Purpose   = "Learning"
}
