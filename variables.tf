# Project configuration variables
variable "project_name" {
  description = "Name of the project"
  type        = string
  default     = "nodejs-backend"
}

variable "environment" {
  description = "Environment name (e.g., dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "aws_region" {
  description = "AWS region for resources"
  type        = string
  default     = "us-east-1"
}

# VPC configuration variables
variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for private subnets"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets"
  type        = list(string)
  default     = ["10.0.101.0/24", "10.0.102.0/24"]
}

# GitHub repository configuration
variable "github_owner" {
  description = "GitHub repository owner"
  type        = string
}

variable "github_repo" {
  description = "GitHub repository name"
  type        = string
}

variable "github_branch" {
  description = "GitHub branch to track"
  type        = string
  default     = "main"
}

variable "github_token_secret" {
  description = "AWS Secrets Manager secret name containing GitHub personal access token"
  type        = string
  default     = "github-token"
}

# ECS configuration variables
variable "container_port" {
  description = "Port the container listens on"
  type        = number
  default     = 3000
}

variable "ecs_desired_capacity" {
  description = "Desired number of ECS tasks"
  type        = number
  default     = 2
}

variable "ecs_min_capacity" {
  description = "Minimum number of ECS tasks"
  type        = number
  default     = 1
}

variable "ecs_max_capacity" {
  description = "Maximum number of ECS tasks"
  type        = number
  default     = 10
}

variable "ecs_cpu" {
  description = "CPU units for ECS task (256, 512, 1024, 2048, 4096)"
  type        = number
  default     = 512
}

variable "ecs_memory" {
  description = "Memory for ECS task in MB"
  type        = number
  default     = 1024
}

# Application secrets
variable "application_secrets" {
  description = "Map of application secrets to store in Secrets Manager"
  type        = map(string)
  default = {
    DATABASE_URL    = "postgresql://localhost:5432/myapp"
    JWT_SECRET      = "your-jwt-secret-here"
    API_KEY         = "your-api-key-here"
    REDIS_URL       = "redis://localhost:6379"
  }
  sensitive = true
}

# Notification configuration
variable "notification_email" {
  description = "Email address for pipeline notifications"
  type        = string
}