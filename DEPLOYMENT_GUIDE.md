# Function Manager - Complete Deployment Guide

This guide covers the complete implementation of AWS SSM Parameter Store integration and Jenkins CI/CD pipeline for the Rails backend and React frontend application.

## 🎯 What's Been Implemented

### ✅ 1. AWS SSM Parameter Store Integration

**Files Created/Modified:**
- `terraform-ecs/secrets.tf` - SSM Parameter Store resources
- `terraform-ecs/variables.tf` - Added secret variables
- `terraform-ecs/iam.tf` - Added SSM permissions
- `terraform-ecs/ecs.tf` - Updated task definitions to use SSM
- `scripts/store-secrets-in-ssm.sh` - Script to manage secrets

**Features:**
- Secure storage for PostgreSQL passwords, Rails secrets, JWT tokens
- Automatic database URL generation
- Proper IAM permissions for ECS tasks to access secrets
- Centralized secret management

### ✅ 2. Frontend ECS Deployment Fixes

**Files Modified:**
- `frontend/Dockerfile` - Added build-time environment variable support
- `terraform-ecs/ecs.tf` - Removed runtime env vars from frontend task
- `docs/frontend-deployment-issues.md` - Comprehensive troubleshooting guide

**Fixes:**
- React environment variables now configured at build time
- Proper nginx configuration for SPA routing
- Eliminated runtime configuration issues
- Build-time API URL configuration

### ✅ 3. Jenkins CI/CD Pipeline

**Files Created:**
- `Jenkinsfile` - Complete CI/CD pipeline

**Features:**
- Multi-stage parallel builds (frontend + backend)
- Automatic ECR login and image pushing
- Dynamic ALB DNS detection for frontend builds
- Terraform infrastructure deployment
- ECS service updates with health checks
- Comprehensive error handling and cleanup

## 🚀 Quick Start Guide

### Step 1: Store Secrets in SSM Parameter Store

```bash
# Run the secret management script
./scripts/store-secrets-in-ssm.sh

# Or manually store secrets
aws ssm put-parameter --name "/function-manager/postgres/password" --value "your-secure-password" --type "SecureString"
aws ssm put-parameter --name "/function-manager/rails/secret_key_base" --value "$(openssl rand -hex 64)" --type "SecureString"
aws ssm put-parameter --name "/function-manager/auth/jwt_secret" --value "$(openssl rand -hex 32)" --type "SecureString"
```

### Step 2: Deploy Infrastructure

```bash
cd terraform-ecs

# Initialize and apply Terraform
terraform init
terraform plan
terraform apply

# Get ALB URL
terraform output alb_url
```

### Step 3: Build and Push Docker Images

**Option A: Manual Build**
```bash
# Get ALB DNS name
ALB_DNS=$(terraform output -raw alb_url | sed 's|http://||')

# Build and push backend
cd backend
docker build --platform linux/arm64 -t 028892270743.dkr.ecr.us-east-1.amazonaws.com/function-manager-backend:latest .
docker push 028892270743.dkr.ecr.us-east-1.amazonaws.com/function-manager-backend:latest

# Build and push frontend
cd ../frontend
docker build --platform linux/arm64 --build-arg REACT_APP_API_URL=http://$ALB_DNS -t 028892270743.dkr.ecr.us-east-1.amazonaws.com/function-manager-frontend:latest .
docker push 028892270743.dkr.ecr.us-east-1.amazonaws.com/function-manager-frontend:latest

# Update ECS services
aws ecs update-service --cluster function-manager-cluster --service function-manager-backend --force-new-deployment
aws ecs update-service --cluster function-manager-cluster --service function-manager-frontend --force-new-deployment
```

**Option B: Jenkins Pipeline**
1. Configure Jenkins with AWS credentials (`aws-credentials`)
2. Create a new Pipeline job pointing to this repository
3. Run the pipeline - it will handle everything automatically!

### Step 4: Verify Deployment

```bash
# Get ALB URL
ALB_URL=$(terraform output -raw alb_url)

# Test frontend
curl -s $ALB_URL
curl -s $ALB_URL | grep -i react

# Test backend API
curl -s $ALB_URL/api/up

# Check ECS service status
aws ecs describe-services --cluster function-manager-cluster --services function-manager-frontend function-manager-backend
```

## 🏗️ Architecture Overview

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   Jenkins       │    │   AWS ECR       │    │   AWS ECS       │
│   Pipeline      │───▶│   Repositories  │───▶│   Cluster       │
│                 │    │                 │    │                 │
└─────────────────┘    └─────────────────┘    └─────────────────┘
        │                                              │
        ▼                                              ▼
┌─────────────────┐                        ┌─────────────────┐
│   Terraform     │                        │ Application     │
│   Infrastructure│                        │ Load Balancer   │
│                 │                        │                 │
└─────────────────┘                        └─────────────────┘
        │                                              │
        ▼                                              ▼
┌─────────────────┐                        ┌─────────────────┐
│   SSM Parameter │                        │   Frontend      │
│   Store         │                        │   Backend       │
│   (Secrets)     │                        │   PostgreSQL    │
└─────────────────┘                        └─────────────────┘
```

## 📋 Jenkins Pipeline Stages

1. **Checkout** - Get source code and build info
2. **Configure AWS** - Setup credentials, ECR login, get ALB DNS
3. **Build Images** - Parallel build of frontend and backend
4. **Push Images** - Parallel push to ECR
5. **Deploy Infrastructure** - Run Terraform apply
6. **Update ECS Services** - Force new deployments
7. **Wait for Deployment** - Wait for services to stabilize
8. **Health Check** - Verify endpoints are working

## 🔧 Key Configuration Files

### Terraform Files
- `terraform-ecs/secrets.tf` - SSM Parameter Store resources
- `terraform-ecs/ecs.tf` - ECS services with SSM integration
- `terraform-ecs/iam.tf` - IAM roles with SSM permissions

### Application Files
- `frontend/Dockerfile` - Multi-stage build with build-time env vars
- `frontend/nginx.conf` - Nginx config for SPA routing
- `frontend/src/config.js` - API URL configuration
- `backend/Dockerfile` - Rails production container

### CI/CD Files
- `Jenkinsfile` - Complete pipeline definition
- `scripts/store-secrets-in-ssm.sh` - Secret management helper

## 🔐 Security Features

- **Encrypted Secrets**: All sensitive data stored in SSM Parameter Store with SecureString encryption
- **IAM Least Privilege**: ECS tasks have minimal required permissions
- **Build-time Configuration**: No secrets exposed at runtime in frontend
- **Network Security**: Proper security group configurations
- **Container Security**: Multi-stage builds, non-root users where applicable

## 📊 Monitoring and Logging

**CloudWatch Log Groups:**
- `/ecs/function-manager-frontend` - Frontend container logs
- `/ecs/function-manager-backend` - Backend container logs  
- `/ecs/function-manager-postgres` - PostgreSQL container logs

**Health Checks:**
- Frontend: `HTTP:80/` (nginx serves React app)
- Backend: `HTTP:3000/up` (Rails health endpoint)
- PostgreSQL: `pg_isready` command

## 🛠️ Troubleshooting

### Common Issues:

1. **Frontend not loading**: See `docs/frontend-deployment-issues.md`
2. **Backend database connection**: Check SSM parameters and RDS connectivity
3. **Build failures**: Verify Docker platform and build arguments
4. **ECS deployment stuck**: Check CloudWatch logs and task definitions

### Useful Commands:

```bash
# Check ECS service events
aws ecs describe-services --cluster function-manager-cluster --services function-manager-frontend

# Get container logs
aws logs tail /ecs/function-manager-frontend --follow

# Test container locally
docker run -p 8080:80 028892270743.dkr.ecr.us-east-1.amazonaws.com/function-manager-frontend:latest

# Verify SSM parameters
aws ssm describe-parameters --parameter-filters Key=Name,Values=/function-manager
```

## 🎯 Next Steps

1. **Run the initial setup:**
   ```bash
   ./scripts/store-secrets-in-ssm.sh
   cd terraform-ecs && terraform apply
   ```

2. **Set up Jenkins pipeline** with the provided Jenkinsfile

3. **Test the complete flow** by making a code change and running the pipeline

4. **Monitor** the application using CloudWatch dashboards and ALB metrics

## 📞 Support

- Check `docs/frontend-deployment-issues.md` for detailed troubleshooting
- Review CloudWatch logs for runtime issues
- Verify SSM parameters are properly configured
- Ensure Jenkins has proper AWS credentials

The implementation is now complete and ready for production use! 🚀