variable "project_name" {
  description = "Name of the project"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "codepipeline_name" {
  description = "Name of the CodePipeline"
  type        = string
}

variable "notification_email" {
  description = "Email address for notifications"
  type        = string
}