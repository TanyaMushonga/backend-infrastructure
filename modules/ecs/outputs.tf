output "cluster_name" {
  description = "Name of the ECS cluster"
  value       = aws_ecs_cluster.main.name
}

output "cluster_arn" {
  description = "ARN of the ECS cluster"
  value       = aws_ecs_cluster.main.arn
}

output "service_name" {
  description = "Name of the ECS service"
  value       = aws_ecs_service.app.name
}

output "service_arn" {
  description = "ARN of the ECS service"
  value       = aws_ecs_service.app.id
}

output "task_definition_arn" {
  description = "ARN of the ECS task definition"
  value       = aws_ecs_task_definition.app.arn
}

output "cloudwatch_log_group_name" {
  description = "Name of the CloudWatch Log Group for ECS"
  value       = aws_cloudwatch_log_group.ecs.name
}

# output "load_balancer_dns" {
#   description = "DNS name of the load balancer"
#   value       = aws_lb.main.dns_name
# }
# 
# output "load_balancer_hosted_zone_id" {
#   description = "Hosted zone ID of the load balancer"
#   value       = aws_lb.main.zone_id
# }
# 
# output "load_balancer_arn" {
#   description = "ARN of the load balancer"
#   value       = aws_lb.main.arn
# }
# 
# output "target_group_arn" {
#   description = "ARN of the target group"
#   value       = aws_lb_target_group.app.arn
# }

output "ecs_execution_role_arn" {
  description = "ARN of the ECS execution role"
  value       = aws_iam_role.ecs_execution_role.arn
}

output "ecs_task_role_arn" {
  description = "ARN of the ECS task role"
  value       = aws_iam_role.ecs_task_role.arn
}