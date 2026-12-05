output "ssm_parameter_arn" {
  value = aws_ssm_parameter.cloudwatch_agent_config.arn
}

output "ssm_parameter_name" {
  value = aws_ssm_parameter.cloudwatch_agent_config.name
}