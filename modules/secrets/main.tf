# Secrets Manager Module - Secure storage for application secrets
# Creates AWS Secrets Manager secret to store environment variables and sensitive data

# AWS Secrets Manager secret for application configuration
resource "aws_secretsmanager_secret" "app_secrets" {
  name                    = "${var.project_name}-${var.environment}-secrets"
  description             = "Application secrets for ${var.project_name} ${var.environment} environment"
  recovery_window_in_days = 7

  tags = {
    Name        = "${var.project_name}-${var.environment}-secrets"
    Environment = var.environment
  }
}

# Store the secrets in the secret
resource "aws_secretsmanager_secret_version" "app_secrets" {
  secret_id     = aws_secretsmanager_secret.app_secrets.id
  secret_string = jsonencode(var.secrets)
}

# Create GitHub token secret for CodePipeline
resource "aws_secretsmanager_secret" "github_token" {
  name                    = "${var.project_name}-${var.environment}-github-token"
  description             = "GitHub personal access token for CodePipeline"
  recovery_window_in_days = 7

  tags = {
    Name        = "${var.project_name}-${var.environment}-github-token"
    Environment = var.environment
  }
}

# Placeholder for GitHub token - must be manually added
resource "aws_secretsmanager_secret_version" "github_token" {
  secret_id     = aws_secretsmanager_secret.github_token.id
  secret_string = jsonencode({
    token = "REPLACE_WITH_YOUR_GITHUB_TOKEN"
  })

  lifecycle {
    ignore_changes = [secret_string]
  }
}