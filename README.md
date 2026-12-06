# AWS 3-Tier Architecture with Terraform

This project demonstrates a classic 3-tier cloud architecture in AWS, fully deployed using **Terraform**.

The goal is to build a secure, highly available (HA) environment with strict isolation between the public and private layers.

## Terraform variables

Copy the example variables file and adjust the values for your environment:

```sh
cp terraform.tfvars.example terraform.tfvars
```

In particular, set your IAM principal ARNs, EC2 key pair name, public IP
address for bastion SSH access, and notification email. Make sure
the AMI is available in your chosen AWS region. `terraform.tfvars` is ignored
by Git. Keep secrets and personal values out of the example file.

## Resource tagging

Configure common resource tags through the required `resource_tags` map in
`terraform.tfvars`. The AWS provider applies them to every resource that supports
tags. Resource-specific `Name` tags remain defined in their respective modules.

```hcl
resource_tags = {
  Project     = "aws-high-availability-web-architecture"
  Environment = "development"
  ManagedBy   = "Terraform"
}
```

## Architecture - Overview

The project provisions the following resources within a single VPC - `10.10.0.0/16`:

- **Public Layer:**
    - 3 public subnets - across different Availability Zones - AZ1, AZ2, AZ3.
    - Application Load Balancer - ALB - the entry point for internet traffic.
    - Internet Gateway - IGW - provides connectivity to the outside world.
    - NAT Gateway - deployed in a single public subnet to allow private subnets to access the internet (e.g. for package updates) while reducing NAT Gateway costs.
    - Bastion Host - a hardened EC2 instance in a public subnet, used exclusively for secure SSH access to private instances.
- **Private Layer:**
    - 3 private subnets - in AZ1, AZ2, AZ3.
    - EC2 instances managed by an Auto Scaling Group - hosting the application and not directly accessible from the internet.
    - Target Group - routes traffic from the ALB to the appropriate EC2 instances.
- **Data Layer and Connectivity:**
    - VPC Gateway Endpoint for DynamoDB - provides secure, private connectivity from private subnets to DynamoDB without traversing the public internet or NAT Gateway - cost-optimized.
    - Interface VPC endpoints for CloudWatch Metrics and CloudWatch Logs - let private instances publish metrics and logs over private connections, without using the NAT Gateway.
- **Scaling and Notifications:**
    - Auto Scaling Group - manages instances in the private subnets across all Availability Zones.
    - Target tracking scaling policy - adjusts capacity to maintain approximately 60% average CPU utilization.
    - Capacity - minimum 3, desired 3, and maximum 6 instances.
    - ELB health checks - replace unhealthy instances and maintain application availability.
    - SNS topic - sends ASG notifications for instance launches, terminations, and launch or termination errors to a configured email address.

## Auto Scaling and SNS configuration

The private EC2 instances are created from a launch template and managed by an
Auto Scaling Group named `application-instances-asg`. The group uses the private
subnets, the ALB target group, ELB health checks, and a rack spread placement
group.

The SNS module creates the `asg-notifications` topic and an email subscription
for `asg_notification_email`. AWS sends a confirmation email after deployment.
The subscription must be confirmed before notifications are delivered.

ASG notifications cover:

- successful instance launches,
- successful instance terminations,
- instance launch failures,
- instance termination failures.

## CloudWatch dashboard

The `application-dashboard` CloudWatch dashboard shows ALB request counts,
response time, HTTP errors and target health; Auto Scaling capacity; bastion CPU
and status checks; DynamoDB consumed capacity and throttle events; and
CloudWatch Agent metrics for CPU, memory, disk, and swap on the Auto Scaling
instances. Auto Scaling group metrics are explicitly enabled at one-minute
granularity. The agent collects instance metrics every 30 seconds and publishes
them to the `CWAgent` namespace. Dashboard graphs display them at one-minute
periods. Bastion EC2 metrics use basic monitoring (five-minute intervals).

The CloudWatch Agent configuration is stored in Systems Manager Parameter Store
and fetched by private instances during startup. The agent also sends Nginx
access and error logs to the `cloudwatch-agent-nginx-access.log` and
`cloudwatch-agent-nginx-error.log` CloudWatch log groups. The dashboard includes
log query widgets for both groups. Interface endpoints for CloudWatch Metrics
and CloudWatch Logs are deployed in the private subnets, so agent traffic stays
on the AWS private network rather than traversing the NAT Gateway.

Some graphs only show data when the corresponding traffic or events occur.

# Diagram
![AWS 3-Tier Architecture](docs/ALB%20arhitecture.svg)