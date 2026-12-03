variable "asg_name" {
  type = string
}

variable "aws_region" {
  type = string
}

variable "alb_arn_suffix" {
  type = string
}

variable "target_group_arn_suffix" {
  type = string
}

variable "bastion_instance_id" {
  type = string
}

variable "dynamodb_table_name" {
  type = string
}