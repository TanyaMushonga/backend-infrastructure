#!/bin/bash

# Deployment script for Node.js Backend CI/CD Infrastructure
# This script provides an interactive way to deploy the infrastructure

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if required tools are installed
check_dependencies() {
    print_status "Checking dependencies..."
    
    if ! command -v terraform &> /dev/null; then
        print_error "Terraform is not installed. Please install it first."
        exit 1
    fi
    
    if ! command -v aws &> /dev/null; then
        print_error "AWS CLI is not installed. Please install it first."
        exit 1
    fi
    
    # Check AWS credentials
    if ! aws sts get-caller-identity &> /dev/null; then
        print_error "AWS credentials not configured. Please run 'aws configure' first."
        exit 1
    fi
    
    print_success "All dependencies are installed and configured."
}

# Create terraform.tfvars if it doesn't exist
setup_config() {
    if [ ! -f "terraform.tfvars" ]; then
        print_status "Creating terraform.tfvars from example..."
        cp terraform.tfvars.example terraform.tfvars
        
        print_warning "Please edit terraform.tfvars with your actual values before proceeding."
        read -p "Press enter to open terraform.tfvars in your default editor..."
        
        if command -v code &> /dev/null; then
            code terraform.tfvars
        elif command -v nano &> /dev/null; then
            nano terraform.tfvars
        elif command -v vim &> /dev/null; then
            vim terraform.tfvars
        else
            print_warning "No suitable editor found. Please edit terraform.tfvars manually."
        fi
        
        echo
        read -p "Have you updated terraform.tfvars with your values? (y/N): " confirm
        if [[ ! $confirm =~ ^[Yy]$ ]]; then
            print_error "Please update terraform.tfvars and run this script again."
            exit 1
        fi
    else
        print_status "terraform.tfvars already exists."
    fi
}

# Get configuration values from terraform.tfvars
get_config_values() {
    if [ -f "terraform.tfvars" ]; then
        PROJECT_NAME=$(grep '^project_name' terraform.tfvars | cut -d'"' -f2)
        ENVIRONMENT=$(grep '^environment' terraform.tfvars | cut -d'"' -f2)
        AWS_REGION=$(grep '^aws_region' terraform.tfvars | cut -d'"' -f2)
        
        if [ -z "$PROJECT_NAME" ] || [ -z "$ENVIRONMENT" ] || [ -z "$AWS_REGION" ]; then
            print_error "Missing required values in terraform.tfvars"
            exit 1
        fi
    else
        print_error "terraform.tfvars not found"
        exit 1
    fi
}

# Create GitHub token secret
setup_github_token() {
    get_config_values
    
    SECRET_NAME="${PROJECT_NAME}-${ENVIRONMENT}-github-token"
    
    print_status "Checking if GitHub token secret exists..."
    
    if aws secretsmanager describe-secret --secret-id "$SECRET_NAME" &> /dev/null; then
        print_success "GitHub token secret already exists."
        read -p "Do you want to update it? (y/N): " update_token
        if [[ $update_token =~ ^[Yy]$ ]]; then
            echo
            read -s -p "Enter your GitHub personal access token: " GITHUB_TOKEN
            echo
            
            aws secretsmanager update-secret \
                --secret-id "$SECRET_NAME" \
                --secret-string "{\"token\":\"$GITHUB_TOKEN\"}"
            
            print_success "GitHub token secret updated."
        fi
    else
        print_status "Creating GitHub token secret..."
        echo
        print_warning "You need a GitHub personal access token with 'repo' permissions."
        print_warning "Create one at: https://github.com/settings/tokens"
        echo
        read -s -p "Enter your GitHub personal access token: " GITHUB_TOKEN
        echo
        
        if [ -z "$GITHUB_TOKEN" ]; then
            print_error "GitHub token cannot be empty."
            exit 1
        fi
        
        aws secretsmanager create-secret \
            --name "$SECRET_NAME" \
            --description "GitHub token for CodePipeline" \
            --secret-string "{\"token\":\"$GITHUB_TOKEN\"}"
        
        print_success "GitHub token secret created."
    fi
}

# Initialize Terraform
terraform_init() {
    print_status "Initializing Terraform..."
    terraform init
    print_success "Terraform initialized."
}

# Validate Terraform configuration
terraform_validate() {
    print_status "Validating Terraform configuration..."
    terraform validate
    print_success "Terraform configuration is valid."
}

# Create Terraform plan
terraform_plan() {
    print_status "Creating Terraform execution plan..."
    terraform plan -out=tfplan
    print_success "Terraform plan created."
}

# Apply Terraform configuration
terraform_apply() {
    print_status "Applying Terraform configuration..."
    terraform apply tfplan
    print_success "Infrastructure deployed successfully!"
}

# Show deployment information
show_deployment_info() {
    get_config_values
    
    echo
    print_success "=== DEPLOYMENT COMPLETE ==="
    echo
    print_status "Your infrastructure has been deployed with the following components:"
    echo "  • VPC with public and private subnets"
    echo "  • ECS Cluster with Fargate tasks"
    echo "  • Application Load Balancer"
    echo "  • ECR repository for container images"
    echo "  • CodePipeline for CI/CD"
    echo "  • CodeBuild for building and deploying"
    echo "  • CloudWatch for monitoring and logging"
    echo "  • EventBridge for pipeline automation"
    echo "  • Secrets Manager for secure configuration"
    echo
    
    print_status "Getting deployment outputs..."
    
    ALB_DNS=$(terraform output -raw load_balancer_dns 2>/dev/null || echo "Not available")
    ECR_URL=$(terraform output -raw ecr_repository_url 2>/dev/null || echo "Not available")
    PIPELINE_NAME=$(terraform output -raw codepipeline_name 2>/dev/null || echo "Not available")
    
    echo
    print_status "Important URLs and Information:"
    echo "  • Application URL: http://$ALB_DNS"
    echo "  • ECR Repository: $ECR_URL"
    echo "  • Pipeline Name: $PIPELINE_NAME"
    echo
    
    print_status "AWS Console Links:"
    echo "  • ECS Cluster: https://$AWS_REGION.console.aws.amazon.com/ecs/home?region=$AWS_REGION#/clusters"
    echo "  • CodePipeline: https://$AWS_REGION.console.aws.amazon.com/codesuite/codepipeline/pipelines"
    echo "  • CloudWatch: https://$AWS_REGION.console.aws.amazon.com/cloudwatch/home?region=$AWS_REGION"
    echo
    
    print_warning "Next Steps:"
    echo "  1. Add the buildspec.yml file to your GitHub repository"
    echo "  2. Add the Dockerfile to your GitHub repository"
    echo "  3. Push changes to trigger the first pipeline run"
    echo "  4. Monitor the deployment in the AWS Console"
    echo
}

# Main deployment function
deploy() {
    echo
    print_status "=== Node.js Backend CI/CD Infrastructure Deployment ==="
    echo
    
    check_dependencies
    setup_config
    setup_github_token
    terraform_init
    terraform_validate
    terraform_plan
    
    echo
    print_warning "About to apply the Terraform plan and create AWS resources."
    print_warning "This may incur AWS charges."
    echo
    read -p "Do you want to proceed? (y/N): " confirm
    
    if [[ $confirm =~ ^[Yy]$ ]]; then
        terraform_apply
        show_deployment_info
    else
        print_status "Deployment cancelled."
        exit 0
    fi
}

# Destroy infrastructure
destroy() {
    get_config_values
    
    echo
    print_warning "=== DESTROY INFRASTRUCTURE ==="
    print_warning "This will destroy all AWS resources created by this Terraform configuration."
    print_warning "This action cannot be undone!"
    echo
    read -p "Are you sure you want to destroy the infrastructure? (y/N): " confirm
    
    if [[ $confirm =~ ^[Yy]$ ]]; then
        read -p "Type 'destroy' to confirm: " confirm_destroy
        if [ "$confirm_destroy" = "destroy" ]; then
            print_status "Destroying infrastructure..."
            terraform destroy -auto-approve
            print_success "Infrastructure destroyed."
        else
            print_status "Destruction cancelled."
        fi
    else
        print_status "Destruction cancelled."
    fi
}

# Show help
show_help() {
    echo "Usage: $0 [COMMAND]"
    echo
    echo "Commands:"
    echo "  deploy    Deploy the infrastructure (default)"
    echo "  destroy   Destroy the infrastructure"
    echo "  help      Show this help message"
    echo
    echo "Examples:"
    echo "  $0              # Deploy infrastructure"
    echo "  $0 deploy       # Deploy infrastructure"
    echo "  $0 destroy      # Destroy infrastructure"
    echo "  $0 help         # Show help"
}

# Main script logic
case "${1:-deploy}" in
    deploy)
        deploy
        ;;
    destroy)
        destroy
        ;;
    help|--help|-h)
        show_help
        ;;
    *)
        print_error "Unknown command: $1"
        show_help
        exit 1
        ;;
esac