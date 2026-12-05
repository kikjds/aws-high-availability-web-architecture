module "vpc" {
  source                 = "./modules/vpc"
  cidr_range             = var.vpc_cidr_range
  cidr_range_public_azs  = var.cidr_range_public_azs
  cidr_range_private_azs = var.cidr_range_private_azs
}

module "compute" {
  source             = "./modules/compute"
  public_subnet_id   = module.vpc.public_subnet_id
  private_subnet_ids = module.vpc.private_subnet_ids
  vpc_id             = module.vpc.vpc_id
  alb_sg_id          = module.alb.alb_sg_id
  dynamodb_table_arn = module.dynamodb.table_arn
  depends_on         = [module.vpc]
  instance_type      = var.instance_type
  ami_type           = var.ami_type
  ssh_key_name       = var.ssh_key_name
  bastion_allowed_ip = var.bastion_allowed_ip
  ssm_parameter_arn  = module.parameter-store.ssm_parameter_arn
  ssm_parameter_name = module.parameter-store.ssm_parameter_name
}

module "alb" {
  source         = "./modules/alb"
  vpc_id         = module.vpc.vpc_id
  public_subnets = module.vpc.public_subnets
}

module "dynamodb" {
  source                 = "./modules/dynamodb"
  dynamodb_table_name    = var.dynamodb_table_name
  dynamodb_hash_key      = var.dynamodb_hash_key
  dynamodb_range_key     = var.dynamodb_range_key
  vpc_endpoint_id        = module.gw-endpoint.vpc_endpoint_id
  allowed_principal_arns = var.allowed_principal_arns
}

module "gw-endpoint" {
  source                 = "./modules/gw-endpoint"
  vpc_id                 = module.vpc.vpc_id
  private_route_table_id = module.vpc.private_route_table_id
}

module "interface-endpoint" {
  source             = "./modules/interface-endpoint"
  vpc_id             = module.vpc.vpc_id
  private_subnet_ids = module.vpc.private_subnet_ids
  vpc_cidr_range     = var.vpc_cidr_range
}

module "asg" {
  source                               = "./modules/asg"
  private_subnet_ids                   = module.vpc.private_subnet_ids
  private_instances_launch_template_id = module.compute.private_instances_launch_template_id
  target_group_arn                     = module.alb.target_group_arn
  sns_topic_arn                        = module.sns.sns_topic_arn
}

module "cloudwatch" {
  source                  = "./modules/cloudwatch"
  asg_name                = module.asg.asg_name
  aws_region              = var.aws_region
  alb_arn_suffix          = module.alb.alb_arn_suffix
  target_group_arn_suffix = module.alb.target_group_arn_suffix
  bastion_instance_id     = module.compute.bastion_instance_id
  dynamodb_table_name     = module.dynamodb.table_name
}

module "sns" {
  source                 = "./modules/sns"
  asg_notification_email = var.asg_notification_email
}

module "parameter-store" {
  source                  = "./modules/parameter-store"
  monitoring_endpoint_dns = module.interface-endpoint.monitoring_endpoint_dns
  logs_endpoint_dns       = module.interface-endpoint.logs_endpoint_dns
}
