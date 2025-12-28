# Main Terraform configuration for CI/CD pipeline
terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# AWS Provider configuration
provider "aws" {
  region = var.aws_region
  
  default_tags {
    tags = {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "Terraform"
    }
  }
}

# Data sources for availability zones and caller identity
data "aws_availability_zones" "available" {
  state = "available"
}

data "aws_caller_identity" "current" {}

# VPC Module for networking
module "vpc" {
  source = "./modules/vpc"
  
  project_name         = var.project_name
  environment          = var.environment
  vpc_cidr             = var.vpc_cidr
  availability_zones   = data.aws_availability_zones.available.names
  private_subnet_cidrs = var.private_subnet_cidrs
  public_subnet_cidrs  = var.public_subnet_cidrs
}

# Secrets Manager Module for storing environment variables and secrets
module "secrets" {
  source = "./modules/secrets"
  
  project_name = var.project_name
  environment  = var.environment
  secrets      = var.application_secrets
}

# ECR Module for container registry
module "ecr" {
  source = "./modules/ecr"
  
  project_name = var.project_name
  environment  = var.environment
}

# ECS Module for container orchestration
module "ecs" {
  source = "./modules/ecs"
  
  project_name           = var.project_name
  environment            = var.environment
  vpc_id                 = module.vpc.vpc_id
  private_subnet_ids     = module.vpc.private_subnet_ids
  public_subnet_ids      = module.vpc.public_subnet_ids
  ecr_repository_url     = module.ecr.repository_url
  secrets_manager_arn    = module.secrets.secrets_manager_arn
  container_port         = var.container_port
  desired_capacity       = var.ecs_desired_capacity
  min_capacity           = var.ecs_min_capacity
  max_capacity           = var.ecs_max_capacity
  cpu                    = var.ecs_cpu
  memory                 = var.ecs_memory
}

# CodeBuild Module for building Docker images and running Terraform
module "codebuild" {
  source = "./modules/codebuild"
  
  project_name        = var.project_name
  environment         = var.environment
  ecr_repository_url  = module.ecr.repository_url
  ecr_repository_name = module.ecr.repository_name
  ecs_service_name    = module.ecs.service_name
  ecs_cluster_name    = module.ecs.cluster_name
  account_id          = data.aws_caller_identity.current.account_id
  aws_region          = var.aws_region
}

# CodePipeline Module for CI/CD orchestration
module "codepipeline" {
  source = "./modules/codepipeline"
  
  project_name           = var.project_name
  environment            = var.environment
  github_owner           = var.github_owner
  github_repo            = var.github_repo
  github_branch          = var.github_branch
  github_token_secret    = module.secrets.github_token_secret_name
  codebuild_project_name = module.codebuild.project_name
}

# CloudWatch Module for monitoring and logging
module "monitoring" {
  source = "./modules/monitoring"
  
  project_name         = var.project_name
  environment          = var.environment
  ecs_cluster_name     = module.ecs.cluster_name
  ecs_service_name     = module.ecs.service_name
  ecs_log_group_name   = module.ecs.cloudwatch_log_group_name
  codepipeline_name    = module.codepipeline.pipeline_name
  codebuild_project_name = module.codebuild.project_name
}

# EventBridge Module for pipeline automation
module "eventbridge" {
  source = "./modules/eventbridge"
  
  project_name         = var.project_name
  environment          = var.environment
  codepipeline_name    = module.codepipeline.pipeline_name
  notification_email   = var.notification_email
}