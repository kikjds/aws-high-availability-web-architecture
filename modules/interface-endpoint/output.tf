output "monitoring_vpc_endpoint_id" {
  value = aws_vpc_endpoint.monitoring.id
}

output "logs_vpc_endpoint_id" {
  value = aws_vpc_endpoint.logs.id
}

output "interface_endpoint_security_group_id" {
  value = aws_security_group.interface_endpoint.id
}

output "monitoring_endpoint_dns" {
  value = aws_vpc_endpoint.monitoring.dns_entry[0].dns_name
}

output "logs_endpoint_dns" {
  value = aws_vpc_endpoint.logs.dns_entry[0].dns_name
}
