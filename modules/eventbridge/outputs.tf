output "rule_arn" {
  description = "ARN of the EventBridge rule"
  value       = aws_cloudwatch_event_rule.codepipeline_state_change.arn
}

output "codebuild_rule_arn" {
  description = "ARN of the CodeBuild EventBridge rule"
  value       = aws_cloudwatch_event_rule.codebuild_state_change.arn
}

output "sns_topic_arn" {
  description = "ARN of the SNS topic for notifications"
  value       = aws_sns_topic.pipeline_notifications.arn
}

output "lambda_function_arn" {
  description = "ARN of the Lambda function for automation"
  value       = aws_lambda_function.pipeline_automation.arn
}

output "lambda_function_name" {
  description = "Name of the Lambda function for automation"
  value       = aws_lambda_function.pipeline_automation.function_name
}