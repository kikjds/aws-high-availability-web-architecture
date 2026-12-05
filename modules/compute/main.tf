// Bastion sg
resource "aws_security_group" "bastion_sg" {
  name        = "bastion-sg"
  description = "Allow ssh traffic to bastion instance"
  vpc_id      = var.vpc_id

  tags = {
    Name = "bastion-sg"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]

  }

}

resource "aws_vpc_security_group_ingress_rule" "bastion_sg_ingress_rule" {
  security_group_id = aws_security_group.bastion_sg.id
  cidr_ipv4         = "${var.bastion_allowed_ip}/32"
  from_port         = 22
  ip_protocol       = "tcp"
  to_port           = 22
}

// Private instances sg
resource "aws_security_group" "private_sg" {
  name        = "private-sg"
  description = "Allow private ssh and http connection from bastion"
  vpc_id      = var.vpc_id

  tags = {
    Name = "private-sg"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]

  }
}

resource "aws_vpc_security_group_ingress_rule" "private_sg_ssh_ingress_rule" {
  security_group_id            = aws_security_group.private_sg.id
  referenced_security_group_id = aws_security_group.bastion_sg.id
  from_port                    = 22
  ip_protocol                  = "tcp"
  to_port                      = 22
}

resource "aws_vpc_security_group_ingress_rule" "private_sg_http_ingress_rule" {
  security_group_id            = aws_security_group.private_sg.id
  referenced_security_group_id = var.alb_sg_id
  from_port                    = 80
  ip_protocol                  = "tcp"
  to_port                      = 80
}


// Bastion ec2
resource "aws_instance" "bastion" {
  ami                    = var.ami_type
  instance_type          = var.instance_type
  subnet_id              = var.public_subnet_id
  vpc_security_group_ids = [aws_security_group.bastion_sg.id]
  key_name               = var.ssh_key_name
  tags = {
    Name = "bastion"
  }
}

// Private instances iam role
resource "aws_iam_role" "private_ec2_role" {
  name = "private-instances-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })
}

resource "aws_iam_instance_profile" "private_ec2_profile" {
  name = "private-instances-profile"
  role = aws_iam_role.private_ec2_role.name
}

resource "aws_iam_role_policy" "private_ec2_dynamodb" {
  name = "private-instances-dynamodb-access"
  role = aws_iam_role.private_ec2_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "dynamodb:BatchGetItem",
          "dynamodb:BatchWriteItem",
          "dynamodb:ConditionCheckItem",
          "dynamodb:DeleteItem",
          "dynamodb:DescribeTable",
          "dynamodb:GetItem",
          "dynamodb:PutItem",
          "dynamodb:Query",
          "dynamodb:Scan",
          "dynamodb:UpdateItem"
        ]
        Resource = [
          var.dynamodb_table_arn,
          "${var.dynamodb_table_arn}/index/*"
        ]
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "cloudwatch_agent_policy" {
  role       = aws_iam_role.private_ec2_role.name
  policy_arn = "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"
}

// Policy for ssm parameter 
resource "aws_iam_role_policy" "ssm_parameter_policy" {
  role = aws_iam_role.private_ec2_role.id
  name = "ssm-parameter-access"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ssm:GetParameter",
          "ssm:GetParameters",
          "ssm:GetParametersByPath"
        ]
        Resource = [
          var.ssm_parameter_arn
        ]
      }
    ]
  })
}

// Private instances launching template
resource "aws_launch_template" "private_instances_template" {
  name          = "Private_instances_nginx_template"
  instance_type = var.instance_type
  key_name      = var.ssh_key_name
  image_id      = var.ami_type
  user_data = base64encode(<<-EOF
                    #!/bin/bash
                    set -e
                    apt update
                    apt install nginx wget -y
                    echo 'Hello world' > /var/www/html/index.nginx-debian.html
                    wget https://amazoncloudwatch-agent.s3.amazonaws.com/debian/amd64/latest/amazon-cloudwatch-agent.deb
                    sudo dpkg -i -E ./amazon-cloudwatch-agent.deb
                    sudo /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl -a fetch-config -s -m ec2 -c ssm:${var.ssm_parameter_name}
                    EOF
  )
  iam_instance_profile {
    arn = aws_iam_instance_profile.private_ec2_profile.arn
  }
  vpc_security_group_ids = [aws_security_group.private_sg.id]

}
