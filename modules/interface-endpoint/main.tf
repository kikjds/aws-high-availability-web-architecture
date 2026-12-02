// Cloudwatch metrics service name
data "aws_vpc_endpoint_service" "monitoring_service" {
  service      = "monitoring"
  service_type = "Interface"
}

// Cloudwatch logs service name
data "aws_vpc_endpoint_service" "logs_service" {
  service      = "logs"
  service_type = "Interface"
}

// Interface endpoint (metrics)
resource "aws_vpc_endpoint" "monitoring" {
  vpc_id            = var.vpc_id
  service_name      = data.aws_vpc_endpoint_service.monitoring_service.service_name
  vpc_endpoint_type = "Interface"
  subnet_ids        = var.private_subnet_ids
  security_group_ids = [
    aws_security_group.interface_endpoint.id
  ]

  private_dns_enabled = true
}

// Interface endpoint (logs)
resource "aws_vpc_endpoint" "logs" {
  vpc_id            = var.vpc_id
  service_name      = data.aws_vpc_endpoint_service.logs_service.service_name
  vpc_endpoint_type = "Interface"
  subnet_ids        = var.private_subnet_ids
  security_group_ids = [
    aws_security_group.interface_endpoint.id
  ]

  private_dns_enabled = true
}

resource "aws_security_group" "interface_endpoint" {
  name        = "interface-endpoint-sg"
  description = "Allow HTTPS traffic to interface endpoints"
  vpc_id      = var.vpc_id

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr_range]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

