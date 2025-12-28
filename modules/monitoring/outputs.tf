output "dashboard_url" {
  description = "URL of the CloudWatch dashboard"
  value       = "https://${data.aws_region.current.name}.console.aws.amazon.com/cloudwatch/home?region=${data.aws_region.current.name}#dashboards:name=${aws_cloudwatch_dashboard.main.dashboard_name}"
}

output "log_group_name" {
  description = "Name of the ECS log group"
  value       = var.ecs_log_group_name
}

# output "log_group_arn" {
#   description = "ARN of the ECS log group"
#   value       = aws_cloudwatch_log_group.ecs.arn
# }


output "sns_topic_arn" {
  description = "ARN of the SNS topic for alerts"
  value       = aws_sns_topic.alerts.arn
}

output "cpu_alarm_arn" {
  description = "ARN of the CPU utilization alarm"
  value       = aws_cloudwatch_metric_alarm.ecs_cpu_high.arn
}

output "memory_alarm_arn" {
  description = "ARN of the memory utilization alarm"
  value       = aws_cloudwatch_metric_alarm.ecs_memory_high.arn
}

output "codebuild_alarm_arn" {
  description = "ARN of the CodeBuild failure alarm"
  value       = aws_cloudwatch_metric_alarm.codebuild_failed.arn
}