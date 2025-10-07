# EventBridge Module - Event-driven automation for pipeline events
# Creates EventBridge rules to trigger actions on pipeline success/failure

# EventBridge rule for CodePipeline state changes
resource "aws_cloudwatch_event_rule" "codepipeline_state_change" {
  name        = "${var.project_name}-${var.environment}-pipeline-state-change"
  description = "Capture CodePipeline state changes"

  event_pattern = jsonencode({
    source      = ["aws.codepipeline"]
    detail-type = ["CodePipeline Pipeline Execution State Change"]
    detail = {
      state = ["SUCCEEDED", "FAILED"]
      pipeline = [var.codepipeline_name]
    }
  })

  tags = {
    Name        = "${var.project_name}-${var.environment}-pipeline-rule"
    Environment = var.environment
  }
}

# EventBridge rule for CodeBuild state changes
resource "aws_cloudwatch_event_rule" "codebuild_state_change" {
  name        = "${var.project_name}-${var.environment}-codebuild-state-change"
  description = "Capture CodeBuild state changes"

  event_pattern = jsonencode({
    source      = ["aws.codebuild"]
    detail-type = ["CodeBuild Build State Change"]
    detail = {
      build-status = ["SUCCEEDED", "FAILED", "STOPPED"]
    }
  })

  tags = {
    Name        = "${var.project_name}-${var.environment}-codebuild-rule"
    Environment = var.environment
  }
}

# SNS Topic for pipeline notifications
resource "aws_sns_topic" "pipeline_notifications" {
  name = "${var.project_name}-${var.environment}-pipeline-notifications"

  tags = {
    Name        = "${var.project_name}-${var.environment}-pipeline-notifications"
    Environment = var.environment
  }
}

# SNS Topic subscription for email notifications
resource "aws_sns_topic_subscription" "email_notification" {
  topic_arn = aws_sns_topic.pipeline_notifications.arn
  protocol  = "email"
  endpoint  = var.notification_email
}

# EventBridge target for CodePipeline notifications
resource "aws_cloudwatch_event_target" "pipeline_sns" {
  rule      = aws_cloudwatch_event_rule.codepipeline_state_change.name
  target_id = "SendToSNSPipeline"
  arn       = aws_sns_topic.pipeline_notifications.arn

  input_transformer {
    input_paths = {
      pipeline = "$.detail.pipeline"
      state    = "$.detail.state"
      region   = "$.detail.region"
      time     = "$.time"
    }
    input_template = <<EOF
{
  "notification_type": "CodePipeline State Change",
  "pipeline_name": "<pipeline>",
  "state": "<state>",
  "region": "<region>",
  "timestamp": "<time>",
  "message": "Pipeline <pipeline> has <state> in region <region> at <time>"
}
EOF
  }
}

# EventBridge target for CodeBuild notifications
resource "aws_cloudwatch_event_target" "codebuild_sns" {
  rule      = aws_cloudwatch_event_rule.codebuild_state_change.name
  target_id = "SendToSNSCodeBuild"
  arn       = aws_sns_topic.pipeline_notifications.arn

  input_transformer {
    input_paths = {
      project = "$.detail.project-name"
      status  = "$.detail.build-status"
      region  = "$.detail.region"
      time    = "$.time"
    }
    input_template = <<EOF
{
  "notification_type": "CodeBuild State Change",
  "project_name": "<project>",
  "build_status": "<status>",
  "region": "<region>",
  "timestamp": "<time>",
  "message": "CodeBuild project <project> build has <status> in region <region> at <time>"
}
EOF
  }
}

# Lambda function for advanced pipeline automation (optional)
resource "aws_lambda_function" "pipeline_automation" {
  filename         = data.archive_file.lambda_zip.output_path
  function_name    = "${var.project_name}-${var.environment}-pipeline-automation"
  role            = aws_iam_role.lambda_role.arn
  handler         = "index.handler"
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256
  runtime         = "python3.9"
  timeout         = 60

  environment {
    variables = {
      PROJECT_NAME = var.project_name
      ENVIRONMENT  = var.environment
    }
  }

  tags = {
    Name        = "${var.project_name}-${var.environment}-pipeline-automation"
    Environment = var.environment
  }
}

# Lambda function source code
data "archive_file" "lambda_zip" {
  type        = "zip"
  output_path = "/tmp/pipeline_automation.zip"
  source {
    content = <<EOF
import json
import boto3
import os
import logging

logger = logging.getLogger()
logger.setLevel(logging.INFO)

def handler(event, context):
    """
    Lambda function to handle pipeline automation tasks
    """
    logger.info(f"Received event: {json.dumps(event)}")
    
    # Extract event details
    detail = event.get('detail', {})
    source = event.get('source', '')
    
    if source == 'aws.codepipeline':
        handle_pipeline_event(detail)
    elif source == 'aws.codebuild':
        handle_codebuild_event(detail)
    
    return {
        'statusCode': 200,
        'body': json.dumps('Event processed successfully')
    }

def handle_pipeline_event(detail):
    """Handle CodePipeline events"""
    pipeline_name = detail.get('pipeline', '')
    state = detail.get('state', '')
    
    logger.info(f"Pipeline {pipeline_name} state changed to {state}")
    
    if state == 'SUCCEEDED':
        logger.info("Pipeline succeeded - could trigger additional actions here")
        # Add custom logic for successful pipeline
    elif state == 'FAILED':
        logger.info("Pipeline failed - could trigger recovery actions here")
        # Add custom logic for failed pipeline

def handle_codebuild_event(detail):
    """Handle CodeBuild events"""
    project_name = detail.get('project-name', '')
    build_status = detail.get('build-status', '')
    
    logger.info(f"CodeBuild project {project_name} status: {build_status}")
    
    if build_status == 'FAILED':
        logger.info("Build failed - could trigger notification or retry logic")
        # Add custom logic for failed builds
EOF
    filename = "index.py"
  }
}

# EventBridge target for Lambda function
resource "aws_cloudwatch_event_target" "lambda_automation" {
  rule      = aws_cloudwatch_event_rule.codepipeline_state_change.name
  target_id = "TriggerLambdaAutomation"
  arn       = aws_lambda_function.pipeline_automation.arn
}

# Lambda permission for EventBridge
resource "aws_lambda_permission" "allow_eventbridge" {
  statement_id  = "AllowExecutionFromEventBridge"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.pipeline_automation.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.codepipeline_state_change.arn
}