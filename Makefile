# Makefile for managing the CI/CD infrastructure

.PHONY: help init plan apply destroy validate fmt clean check-deps

# Default target
help: ## Show this help message
	@echo "Available targets:"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-15s\033[0m %s\n", $$1, $$2}'

check-deps: ## Check if required tools are installed
	@echo "Checking dependencies..."
	@command -v terraform >/dev/null 2>&1 || { echo "terraform is not installed. Please install it first."; exit 1; }
	@command -v aws >/dev/null 2>&1 || { echo "aws cli is not installed. Please install it first."; exit 1; }
	@echo "All dependencies are installed."

init: check-deps ## Initialize Terraform
	@echo "Initializing Terraform..."
	terraform init

validate: ## Validate Terraform configuration
	@echo "Validating Terraform configuration..."
	terraform validate

fmt: ## Format Terraform files
	@echo "Formatting Terraform files..."
	terraform fmt -recursive

plan: validate ## Create Terraform execution plan
	@echo "Creating Terraform plan..."
	terraform plan -out=tfplan

apply: ## Apply Terraform configuration
	@echo "Applying Terraform configuration..."
	terraform apply tfplan

apply-auto: plan ## Apply Terraform configuration without confirmation
	@echo "Applying Terraform configuration (auto-approve)..."
	terraform apply -auto-approve

destroy: ## Destroy all Terraform-managed infrastructure
	@echo "Destroying infrastructure..."
	terraform destroy

destroy-auto: ## Destroy all infrastructure without confirmation
	@echo "Destroying infrastructure (auto-approve)..."
	terraform destroy -auto-approve

clean: ## Clean up temporary files
	@echo "Cleaning up temporary files..."
	rm -f tfplan
	rm -f .terraform.lock.hcl
	rm -rf .terraform/

setup: ## Setup example configuration files
	@echo "Setting up configuration files..."
	@if [ ! -f terraform.tfvars ]; then \
		cp terraform.tfvars.example terraform.tfvars; \
		echo "Created terraform.tfvars from example. Please edit it with your values."; \
	else \
		echo "terraform.tfvars already exists."; \
	fi

github-token: ## Helper to create GitHub token in Secrets Manager
	@echo "Creating GitHub token secret..."
	@read -p "Enter your project name: " project_name; \
	read -p "Enter environment (dev/staging/prod): " environment; \
	read -s -p "Enter your GitHub personal access token: " github_token; \
	echo; \
	aws secretsmanager create-secret \
		--name "$${project_name}-$${environment}-github-token" \
		--description "GitHub token for CodePipeline" \
		--secret-string "{\"token\":\"$${github_token}\"}" && \
	echo "GitHub token secret created successfully."

update-token: ## Update existing GitHub token in Secrets Manager
	@echo "Updating GitHub token secret..."
	@read -p "Enter your project name: " project_name; \
	read -p "Enter environment (dev/staging/prod): " environment; \
	read -s -p "Enter your new GitHub personal access token: " github_token; \
	echo; \
	aws secretsmanager update-secret \
		--secret-id "$${project_name}-$${environment}-github-token" \
		--secret-string "{\"token\":\"$${github_token}\"}" && \
	echo "GitHub token secret updated successfully."

outputs: ## Show Terraform outputs
	@echo "Terraform outputs:"
	terraform output

state: ## Show Terraform state list
	@echo "Terraform state:"
	terraform state list

logs: ## Tail ECS application logs
	@read -p "Enter your project name: " project_name; \
	read -p "Enter environment: " environment; \
	aws logs tail "/ecs/$${project_name}-$${environment}" --follow

pipeline-status: ## Check CodePipeline status
	@read -p "Enter your project name: " project_name; \
	read -p "Enter environment: " environment; \
	aws codepipeline get-pipeline-state --name "$${project_name}-$${environment}-pipeline"

trigger-pipeline: ## Manually trigger CodePipeline
	@read -p "Enter your project name: " project_name; \
	read -p "Enter environment: " environment; \
	aws codepipeline start-pipeline-execution --name "$${project_name}-$${environment}-pipeline"

ecs-status: ## Check ECS service status
	@read -p "Enter your project name: " project_name; \
	read -p "Enter environment: " environment; \
	aws ecs describe-services \
		--cluster "$${project_name}-$${environment}-cluster" \
		--services "$${project_name}-$${environment}-service"

scale-ecs: ## Scale ECS service
	@read -p "Enter your project name: " project_name; \
	read -p "Enter environment: " environment; \
	read -p "Enter desired task count: " count; \
	aws ecs update-service \
		--cluster "$${project_name}-$${environment}-cluster" \
		--service "$${project_name}-$${environment}-service" \
		--desired-count $${count}

# Development workflow targets
dev-init: setup init ## Initialize for development
	@echo "Development environment initialized."

dev-deploy: dev-init plan apply ## Full development deployment
	@echo "Development deployment completed."

prod-deploy: validate plan ## Production deployment (with manual approval)
	@echo "Production deployment planned. Run 'make apply' to proceed."
	@echo "⚠️  WARNING: This will deploy to production!"

# Environment-specific targets
dev: ## Deploy to development environment
	@echo "Deploying to development..."
	terraform workspace select dev 2>/dev/null || terraform workspace new dev
	$(MAKE) apply-auto

staging: ## Deploy to staging environment
	@echo "Deploying to staging..."
	terraform workspace select staging 2>/dev/null || terraform workspace new staging
	$(MAKE) plan

prod: ## Deploy to production environment
	@echo "Planning production deployment..."
	terraform workspace select prod 2>/dev/null || terraform workspace new prod
	$(MAKE) plan
	@echo "⚠️  Review the plan carefully before running 'make apply'"