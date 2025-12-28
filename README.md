# Node.js Backend CI/CD Infrastructure on AWS

![Architecture Diagram](./aws_architecture_backend_deployment.png)

This Terraform template provisions a complete CI/CD pipeline for a Node.js containerized backend application on AWS. The infrastructure includes all necessary components for automated building, testing, and deployment.

## Architecture Overview

The infrastructure creates the following AWS services:

- **AWS CodePipeline**: Orchestrates the CI/CD workflow
- **AWS CodeBuild**: Builds Docker images and runs tests
- **Amazon ECR**: Stores container images
- **AWS ECS with Fargate**: Runs containerized applications
- **AWS Secrets Manager**: Securely stores environment variables
- **Amazon CloudWatch**: Provides monitoring and logging
- **Amazon EventBridge**: Triggers automation on pipeline events
- **Application Load Balancer**: Routes traffic to ECS tasks
- **VPC with public/private subnets**: Network isolation and security

```mermaid
graph TD
    subgraph VPC ["VPC (Network Isolation)"]
        subgraph Public_Subnets ["Public Subnets"]
            ALB["Application Load Balancer"]
            NAT["NAT Gateway"]
        end

        subgraph Private_Subnets ["Private Subnets"]
            ECS_Service["ECS Service (Fargate)"]
            Tasks["ECS Tasks (Node.js App)"]
        end
    end

    subgraph CI_CD ["CI/CD Pipeline"]
        GitHub[("GitHub Repository")]
        CodePipeline["AWS CodePipeline"]
        CodeBuild["AWS CodeBuild"]
        ECR[("Amazon ECR\n(Container Registry)")]
    end

    subgraph Monitoring ["Monitoring & Secrets"]
        CloudWatch["Amazon CloudWatch\n(Logs & Alarms)"]
        SecretsManager["AWS Secrets Manager\n(Env Vars & Tokens)"]
    end

    %% Traffic Flow
    User((User)) -->|HTTPS| ALB
    ALB -->|HTTP| ECS_Service
    ECS_Service --> Tasks
    Tasks -->|Logs| CloudWatch
    Tasks -->|Get Secrets| SecretsManager
    Tasks -->|Outbound Traffic| NAT

    %% Deployment Flow
    GitHub -->|Push/Merge| CodePipeline
    CodePipeline -->|Source| CodeBuild
    CodeBuild -->|Build & Push| ECR
    CodeBuild -->|Update Service| ECS_Service
    ECS_Service -->|Pull Image| ECR

    classDef aws fill:#FF9900,stroke:#232F3E,color:white;
    classDef git fill:#333,stroke:#333,color:white;
    class ALB,NAT,ECS_Service,Tasks,CodePipeline,CodeBuild,CloudWatch,SecretsManager aws;
    class GitHub git;
```

## Features

- ✅ **Modular Design**: Organized into logical modules for reusability
- ✅ **Security Best Practices**: IAM roles with least privilege principles
- ✅ **Auto Scaling**: ECS service scales based on CPU and memory utilization
- ✅ **Monitoring**: CloudWatch dashboards and alarms
- ✅ **Event-Driven**: EventBridge rules for pipeline automation
- ✅ **Blue-Green Deployments**: ECS rolling deployments with health checks
- ✅ **Environment Separation**: Support for multiple environments (dev, staging, prod)

## Prerequisites

1. **AWS CLI** configured with appropriate permissions
2. **Terraform** >= 1.0 installed
3. **GitHub repository** with your Node.js application
4. **GitHub Personal Access Token** with repo permissions

## Quick Start

### 1. Clone and Configure

```bash
git clone <this-repository>
cd backend-infrastructure
cp terraform.tfvars.example terraform.tfvars
```

### 2. Update Configuration

Edit `terraform.tfvars` with your values:

```hcl
project_name       = "my-nodejs-app"
environment        = "dev"
aws_region         = "us-east-1"
github_owner       = "your-github-username"
github_repo        = "your-repo-name"
notification_email = "your-email@example.com"

application_secrets = {
  DATABASE_URL = "postgresql://your-db-host:5432/your-database"
  JWT_SECRET   = "your-super-secret-jwt-key"
  API_KEY      = "your-third-party-api-key"
  REDIS_URL    = "redis://your-redis-host:6379"
}
```

### 3. Add GitHub Token to Secrets Manager

```bash
aws secretsmanager create-secret \
  --name "my-nodejs-app-dev-github-token" \
  --description "GitHub token for CodePipeline" \
  --secret-string '{"token":"your-github-personal-access-token"}'
```

### 4. Deploy Infrastructure

```bash
terraform init
terraform plan
terraform apply
```

### 5. Set Up Your Application

Add these files to your Node.js repository root:

- `buildspec.yml` (see examples/ directory)
- `Dockerfile` (see examples/ directory)
- `healthcheck.js` (see examples/ directory)

## Module Structure

```
modules/
├── vpc/              # VPC, subnets, NAT gateways
├── secrets/          # Secrets Manager configuration
├── ecr/              # Container registry
├── ecs/              # ECS cluster, service, task definition
├── codebuild/        # Build project configuration
├── codepipeline/     # CI/CD pipeline
├── monitoring/       # CloudWatch dashboards and alarms
└── eventbridge/      # Event-driven automation
```

## Application Requirements

Your Node.js application should:

1. **Listen on the configured port** (default: 3000)
2. **Have a health check endpoint** at `/health`
3. **Include a Dockerfile** in the repository root
4. **Include a buildspec.yml** file for CodeBuild

### Sample Health Check Endpoint

```javascript
app.get("/health", (req, res) => {
  res.status(200).json({
    status: "healthy",
    timestamp: new Date().toISOString(),
  });
});
```

## Environment Variables

The application automatically receives these environment variables:

- `NODE_ENV`: Set to the environment name
- `PORT`: The container port (default: 3000)
- `DATABASE_URL`: From Secrets Manager
- `JWT_SECRET`: From Secrets Manager
- `API_KEY`: From Secrets Manager
- `REDIS_URL`: From Secrets Manager

## Monitoring and Alerting

### CloudWatch Dashboard

Access your monitoring dashboard at:

```
https://<region>.console.aws.amazon.com/cloudwatch/home?region=<region>#dashboards
```

### Alarms

The infrastructure creates alarms for:

- High CPU utilization (>80%)
- High memory utilization (>85%)
- Failed CodeBuild builds

### Notifications

Configure email notifications by setting the `notification_email` variable.

## Security

### IAM Roles

Each service uses dedicated IAM roles with minimal permissions:

- **ECS Execution Role**: Pull images, access Secrets Manager
- **ECS Task Role**: Runtime permissions for the application
- **CodeBuild Role**: Build and push images, update ECS
- **CodePipeline Role**: Orchestrate the pipeline

### Network Security

- ECS tasks run in private subnets
- Load balancer in public subnets
- Security groups restrict traffic

### Secrets Management

- Application secrets stored in AWS Secrets Manager
- GitHub token secured in Secrets Manager
- No plaintext secrets in configuration

## Scaling

### Auto Scaling

ECS service automatically scales based on:

- CPU utilization (target: 70%)
- Memory utilization (target: 80%)

### Manual Scaling

Adjust these variables:

```hcl
ecs_desired_capacity = 2    # Default number of tasks
ecs_min_capacity     = 1    # Minimum tasks
ecs_max_capacity     = 10   # Maximum tasks
```

## Troubleshooting

### Common Issues

1. **Pipeline fails at source stage**

   - Verify GitHub token has correct permissions
   - Check repository name and branch

2. **Build fails**

   - Check buildspec.yml syntax
   - Verify Dockerfile builds locally
   - Review CodeBuild logs in CloudWatch

3. **ECS tasks fail health checks**

   - Ensure `/health` endpoint returns 200
   - Check application logs in CloudWatch
   - Verify container port configuration

4. **Access denied errors**
   - Review IAM roles and policies
   - Check security group configurations

### Useful Commands

```bash
# View ECS service status
aws ecs describe-services --cluster <cluster-name> --services <service-name>

# Check CodePipeline status
aws codepipeline get-pipeline-state --name <pipeline-name>

# View application logs
aws logs tail /ecs/<project-name>-<environment> --follow

# Manual deployment trigger
aws codepipeline start-pipeline-execution --name <pipeline-name>
```

## Cost Optimization

### Development Environment

For development, consider:

```hcl
ecs_desired_capacity = 1
ecs_cpu              = 256
ecs_memory           = 512
```

### Production Environment

For production, consider:

```hcl
ecs_desired_capacity = 3
ecs_cpu              = 1024
ecs_memory           = 2048
```

## Clean Up

To destroy all resources:

```bash
terraform destroy
```

**Note**: Some resources like S3 buckets and CloudWatch logs may need manual cleanup.

## Support

For issues and questions:

1. Check the [Troubleshooting](#troubleshooting) section
2. Review AWS CloudWatch logs
3. Consult AWS documentation for specific services

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test thoroughly
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.
