output "app_server_sg_id" {
  description = "Security group ID for app server"
  value       = aws_security_group.app_server.id
}

output "monitoring_server_sg_id" {
  description = "Security group ID for monitoring server"
  value       = aws_security_group.monitoring_server.id
}
