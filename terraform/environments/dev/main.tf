# Main Terraform configuration - This ties everything together

terraform {
  required_version = ">= 1.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = var.common_tags
  }
}

# ============================================
# SSH KEY PAIR
# ============================================

resource "tls_private_key" "ssh_key" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "aws_key_pair" "deployer" {
  key_name   = "${var.project_name}-${var.environment}-key"
  public_key = tls_private_key.ssh_key.public_key_openssh
}

resource "local_file" "private_key" {
  content         = tls_private_key.ssh_key.private_key_pem
  filename        = "${path.module}/../../ssh-keys/${var.project_name}-${var.environment}-key.pem"
  file_permission = "0400"
}

# ============================================
# VPC MODULE
# ============================================

module "vpc" {
  source = "../../modules/vpc"

  project_name        = var.project_name
  environment         = var.environment
  vpc_cidr            = var.vpc_cidr
  public_subnet_cidr  = var.public_subnet_cidr
  availability_zone   = "${var.aws_region}a"
  tags                = var.common_tags
}

# ============================================
# SECURITY GROUPS MODULE
# ============================================

module "security_groups" {
  source = "../../modules/security_groups"

  project_name     = var.project_name
  environment      = var.environment
  vpc_id           = module.vpc.vpc_id
  allowed_ssh_cidr = var.allowed_ssh_cidr
  tags             = var.common_tags

  depends_on = [module.vpc]
}

# ============================================
# APPLICATION SERVER
# ============================================

module "app_server" {
  source = "../../modules/ec2"

  project_name       = var.project_name
  environment        = var.environment
  instance_name      = "${var.project_name}-${var.environment}-app-server"
  instance_type      = var.app_instance_type
  subnet_id          = module.vpc.public_subnet_id
  security_group_ids = [module.security_groups.app_server_sg_id]
  key_name           = aws_key_pair.deployer.key_name
  user_data          = file("${path.module}/../../scripts/install_app.sh")
  root_volume_size   = 20

  tags = merge(
    var.common_tags,
    {
      Role = "Application Server"
      Type = "Python Flask"
    }
  )

  depends_on = [module.security_groups]
}

# ============================================
# MONITORING SERVER
# ============================================

module "monitoring_server" {
  source = "../../modules/ec2"

  project_name       = var.project_name
  environment        = var.environment
  instance_name      = "${var.project_name}-${var.environment}-monitoring-server"
  instance_type      = var.monitoring_instance_type
  subnet_id          = module.vpc.public_subnet_id
  security_group_ids = [module.security_groups.monitoring_server_sg_id]
  key_name           = aws_key_pair.deployer.key_name
  user_data          = templatefile("${path.module}/../../scripts/install_monitoring.sh", {
    app_server_ip = module.app_server.instance_private_ip
  })
  root_volume_size = 30

  tags = merge(
    var.common_tags,
    {
      Role = "Monitoring Server"
      Type = "Prometheus + Grafana"
    }
  )

  depends_on = [module.security_groups, module.app_server]
}
