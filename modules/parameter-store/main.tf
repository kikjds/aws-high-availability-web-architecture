resource "aws_ssm_parameter" "cloudwatch_agent_config" {
  name = "cloudwatch-agent-config"
  type = "String"
  value = jsonencode({
    "metrics" : {
      "endpoint_override" : "https://${var.monitoring_endpoint_dns}",
      "metrics_collected" : {
        "cpu" : {
          "measurement" : ["cpu_usage_user", "cpu_usage_system", "cpu_usage_steal"],
          "totalcpu" : true,
          "metrics_collection_interval" : 30
        },
        "disk" : {
          "measurement" : ["free", "total", "used", "used_percent"],
          "metrics_collection_interval" : 30
        },
        "swap" : {
          "measurement" : ["free", "used", "used_percent"],
          "metrics_collection_interval" : 30
        },
        "mem" : {
          "measurement" : ["active", "available", "available_percent", "free", "used", "used_percent"],
          "metrics_collection_interval" : 30
        }
      },
      "append_dimensions" : {
        "ImageId" : "$${aws:ImageId}",
        "InstanceId" : "$${aws:InstanceId}",
        "InstanceType" : "$${aws:InstanceType}",
        "AutoScalingGroupName" : "$${aws:AutoScalingGroupName}"
      }
    },
    "logs" : {
      "endpoint_override" : "https://${var.logs_endpoint_dns}",
      "logs_collected" : {
        "files" : {
          "collect_list" : [
            {
              "file_path" : "/var/log/nginx/access.log",
              "log_group_name" : "cloudwatch-agent-nginx-access.log",
              "log_stream_name" : "{instance_id}-nginx-access"
            },
            {
              "file_path" : "/var/log/nginx/error.log",
              "log_group_name" : "cloudwatch-agent-nginx-error.log",
              "log_stream_name" : "{instance_id}-nginx-error"
            }
          ]
        }
      },

    }
  })
}
