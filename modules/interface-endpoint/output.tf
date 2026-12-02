output "monitoring_vpc_endpoint_id" {
  description = "CloudWatch monitoring interface endpoint ID"
  value       = aws_vpc_endpoint.monitoring.id
}

output "logs_vpc_endpoint_id" {
  description = "CloudWatch logs interface endpoint ID"
  value       = aws_vpc_endpoint.logs.id
}

output "interface_endpoint_security_group_id" {
  description = "Security group ID for interface endpoints"
  value       = aws_security_group.interface_endpoint.id
}