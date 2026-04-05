# Outputs - Display important information after terraform apply

output "ssh_private_key_path" {
  description = "Path to SSH private key"
  value       = local_file.private_key.filename
}

output "app_server_public_ip" {
  description = "Application server public IP"
  value       = module.app_server.instance_public_ip
}

output "app_server_ssh_command" {
  description = "SSH command for app server"
  value       = "ssh -i ${local_file.private_key.filename} ubuntu@${module.app_server.instance_public_ip}"
}

output "app_server_url" {
  description = "Application URL"
  value       = "http://${module.app_server.instance_public_ip}:5000"
}

output "monitoring_server_public_ip" {
  description = "Monitoring server public IP"
  value       = module.monitoring_server.instance_public_ip
}

output "monitoring_server_ssh_command" {
  description = "SSH command for monitoring server"
  value       = "ssh -i ${local_file.private_key.filename} ubuntu@${module.monitoring_server.instance_public_ip}"
}

output "prometheus_url" {
  description = "Prometheus URL"
  value       = "http://${module.monitoring_server.instance_public_ip}:9090"
}

output "grafana_url" {
  description = "Grafana URL"
  value       = "http://${module.monitoring_server.instance_public_ip}:3000"
}

output "grafana_default_credentials" {
  description = "Grafana default login"
  value       = "Username: admin, Password: admin (change on first login)"
}

output "vpc_id" {
  description = "VPC ID"
  value       = module.vpc.vpc_id
}

output "important_notes" {
  description = "Important setup notes"
  value       = <<-EOT
  
  ========================================
  SETUP COMPLETE! Next Steps:
  ========================================
  
  1. SSH to App Server:
     ${module.app_server.instance_public_ip != "" ? "ssh -i ${local_file.private_key.filename} ubuntu@${module.app_server.instance_public_ip}" : "Waiting for IP..."}
  
  2. Check Application:
     http://${module.app_server.instance_public_ip}:5000
  
  3. Access Prometheus:
     http://${module.monitoring_server.instance_public_ip}:9090
  
  4. Access Grafana:
     http://${module.monitoring_server.instance_public_ip}:3000
     Login: admin/admin
  
  5. View Metrics:
     http://${module.app_server.instance_public_ip}:5000/metrics
  
  ========================================
  Wait 5-10 minutes for installations to complete!
  ========================================
  
  EOT
}
