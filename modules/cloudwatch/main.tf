resource "aws_cloudwatch_dashboard" "dashboard" {
  dashboard_name = "application-dashboard"
  dashboard_body = jsonencode({
    widgets = concat([
      {
        type = "metric", x = 0, y = 0, width = 12, height = 6
        properties = {
          title  = "ALB requests"
          region = var.aws_region
          period = 60
          stat   = "Sum"
          metrics = [
            ["AWS/ApplicationELB", "RequestCount", "LoadBalancer", var.alb_arn_suffix]
          ]
        }
      },
      {
        type = "metric", x = 12, y = 0, width = 12, height = 6
        properties = {
          title  = "ALB response time (seconds)"
          region = var.aws_region
          period = 60
          stat   = "Average"
          metrics = [
            ["AWS/ApplicationELB", "TargetResponseTime", "LoadBalancer", var.alb_arn_suffix, "TargetGroup", var.target_group_arn_suffix]
          ]
        }
      },
      {
        type = "metric", x = 0, y = 6, width = 12, height = 6
        properties = {
          title  = "ALB and target HTTP errors"
          region = var.aws_region
          period = 60
          stat   = "Sum"
          metrics = [
            ["AWS/ApplicationELB", "HTTPCode_ELB_4XX_Count", "LoadBalancer", var.alb_arn_suffix],
            ["AWS/ApplicationELB", "HTTPCode_ELB_5XX_Count", "LoadBalancer", var.alb_arn_suffix],
            ["AWS/ApplicationELB", "HTTPCode_Target_4XX_Count", "LoadBalancer", var.alb_arn_suffix, "TargetGroup", var.target_group_arn_suffix],
            ["AWS/ApplicationELB", "HTTPCode_Target_5XX_Count", "LoadBalancer", var.alb_arn_suffix, "TargetGroup", var.target_group_arn_suffix]
          ]
        }
      },
      {
        type = "metric", x = 12, y = 6, width = 12, height = 6
        properties = {
          title  = "Target health"
          region = var.aws_region
          period = 60
          stat   = "Average"
          metrics = [
            ["AWS/ApplicationELB", "HealthyHostCount", "LoadBalancer", var.alb_arn_suffix, "TargetGroup", var.target_group_arn_suffix],
            ["AWS/ApplicationELB", "UnHealthyHostCount", "LoadBalancer", var.alb_arn_suffix, "TargetGroup", var.target_group_arn_suffix]
          ]
        }
      },
      {
        type = "metric", x = 0, y = 12, width = 12, height = 6
        properties = {
          title  = "Auto Scaling capacity"
          region = var.aws_region
          period = 60
          stat   = "Average"
          metrics = [
            ["AWS/AutoScaling", "GroupDesiredCapacity", "AutoScalingGroupName", var.asg_name],
            ["AWS/AutoScaling", "GroupInServiceInstances", "AutoScalingGroupName", var.asg_name],
            ["AWS/AutoScaling", "GroupPendingInstances", "AutoScalingGroupName", var.asg_name],
            ["AWS/AutoScaling", "GroupMinSize", "AutoScalingGroupName", var.asg_name],
            ["AWS/AutoScaling", "GroupMaxSize", "AutoScalingGroupName", var.asg_name]
          ]
        }
      },
      {
        type = "metric", x = 12, y = 12, width = 12, height = 6
        properties = {
          title  = "Bastion CPU and status checks"
          region = var.aws_region
          period = 300
          metrics = [
            ["AWS/EC2", "CPUUtilization", "InstanceId", var.bastion_instance_id, { stat = "Average", label = "CPU utilization (%)" }],
            ["AWS/EC2", "StatusCheckFailed", "InstanceId", var.bastion_instance_id, { stat = "Maximum", label = "Status check failed", yAxis = "right" }]
          ]
        }
      },
      {
        type = "metric", x = 0, y = 18, width = 12, height = 6
        properties = {
          title  = "DynamoDB consumed capacity"
          region = var.aws_region
          period = 60
          stat   = "Sum"
          metrics = [
            ["AWS/DynamoDB", "ConsumedReadCapacityUnits", "TableName", var.dynamodb_table_name],
            ["AWS/DynamoDB", "ConsumedWriteCapacityUnits", "TableName", var.dynamodb_table_name]
          ]
        }
      },
      {
        type = "metric", x = 12, y = 18, width = 12, height = 6
        properties = {
          title  = "DynamoDB throttle events"
          region = var.aws_region
          period = 60
          stat   = "Sum"
          metrics = [
            ["AWS/DynamoDB", "ReadThrottleEvents", "TableName", var.dynamodb_table_name],
            ["AWS/DynamoDB", "WriteThrottleEvents", "TableName", var.dynamodb_table_name]
          ]
        }
      }
      ], [
      for metric in [
        "cpu_usage_user", "cpu_usage_system", "cpu_usage_steal",
        "disk_free", "disk_total", "disk_used", "disk_used_percent",
        "swap_free", "swap_used", "swap_used_percent",
        "mem_active", "mem_available", "mem_available_percent",
        "mem_free", "mem_used", "mem_used_percent"
        ] : {
        type   = "metric"
        width  = 12
        height = 6

        properties = {
          title  = metric
          region = var.aws_region
          view   = "timeSeries"
          metrics = [[{
            expression = "SEARCH('Namespace=\"CWAgent\" MetricName=\"${metric}\" AutoScalingGroupName=\"${var.asg_name}\"', 'Average', 60)"
            id         = "e1"
          }]]
        }
      }
      ], [
      for log_group in [
        "cloudwatch-agent-nginx-access.log",
        "cloudwatch-agent-nginx-error.log"
        ] : {
        type   = "log"
        width  = 12
        height = 6

        properties = {
          title  = log_group
          region = var.aws_region
          view   = "table"
          query  = "SOURCE '${log_group}' | fields @timestamp, @logStream, @message | sort @timestamp desc | limit 100"
        }
      }
    ])
  })
}
