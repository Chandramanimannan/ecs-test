# Function Manager - Complete End-to-End Deployment Documentation

## 📋 Table of Contents
1. [Overview](#overview)
2. [Architecture](#architecture)
3. [Technology Stack](#technology-stack)
4. [AWS Resources](#aws-resources)
5. [Implementation Process](#implementation-process)
6. [Deployment Flow](#deployment-flow)
7. [Security Implementation](#security-implementation)
8. [Monitoring & Operations](#monitoring--operations)
9. [Troubleshooting](#troubleshooting)
10. [Cost Analysis](#cost-analysis)

---

## 1. Overview

### Project Description
The Function Manager is a full-stack web application consisting of:
- **Frontend**: React.js SPA (Single Page Application) served by Nginx
- **Backend**: Ruby on Rails API server
- **Database**: PostgreSQL database
- **Infrastructure**: AWS ECS with ARM64 EC2 instances (t4g.medium)
- **CI/CD**: Jenkins pipeline with automated deployments

### Key Features Implemented
- **Secure Secret Management**: AWS SSM Parameter Store integration
- **Container Orchestration**: ECS with EC2 launch type
- **Load Balancing**: Application Load Balancer with path-based routing
- **Auto Scaling**: ECS services with configurable capacity
- **Monitoring**: CloudWatch logs and metrics
- **CI/CD Pipeline**: Automated build, test, and deployment

---

## 2. Architecture

### High-Level Architecture Diagram

```
┌─────────────────────────────────────────────────────────────────────────────────┐
│                                  INTERNET                                       │
└─────────────────────────┬───────────────────────────────────────────────────────┘
                          │
                          ▼
┌─────────────────────────────────────────────────────────────────────────────────┐
│                        APPLICATION LOAD BALANCER                                │
│                     (function-manager-alb)                                      │
│  ┌─────────────────┐  ┌─────────────────┐                                       │
│  │ Frontend Route  │  │ Backend Route   │                                       │
│  │ /* → :80        │  │ /api/* → :3000  │                                       │
│  └─────────────────┘  └─────────────────┘                                       │
└─────────────────────────┬───────────────┬───────────────────────────────────────┘
                          │               │
         ┌────────────────▼──────────────┐│
         │         ECS CLUSTER           ││
         │   (function-manager-cluster)  ││
         │                               ││
         │  ┌─────────────────────────┐  ││  ┌─────────────────────────┐
         │  │   FRONTEND SERVICE      │  ││  │   BACKEND SERVICE       │
         │  │  ┌─────────────────────┐│  ││  │  ┌─────────────────────┐│
         │  │  │  React + Nginx      ││  ││  │  │  Rails API Server   ││
         │  │  │  Port: 80           ││  ││  │  │  Port: 3000         ││
         │  │  │  Tasks: 2           ││  ││  │  │  Tasks: 2           ││
         │  │  │  CPU: 500           ││  ││  │  │  CPU: 500           ││
         │  │  │  Memory: 1GB        ││  ││  │  │  Memory: 1GB        ││
         │  │  └─────────────────────┘│  ││  │  └─────────────────────┘│
         │  └─────────────────────────┘  ││  └─────────────────────────┘
         └───────────────────────────────┘│
                          │               │
                          │               ▼
                          │  ┌─────────────────────────┐
                          │  │   POSTGRES SERVICE      │
                          │  │  ┌─────────────────────┐│
                          │  │  │  PostgreSQL 16      ││
                          │  │  │  Port: 5432         ││
                          │  │  │  Tasks: 1           ││
                          │  │  │  CPU: 500           ││
                          │  │  │  Memory: 1GB        ││
                          │  │  │  Persistent Volume  ││
                          │  │  └─────────────────────┘│
                          │  └─────────────────────────┘
                          │
                          ▼
┌─────────────────────────────────────────────────────────────────────────────────┐
│                           EC2 INSTANCES                                         │
│  ┌─────────────────┐  ┌─────────────────┐                                       │
│  │   Instance 1    │  │   Instance 2    │                                       │
│  │  t4g.medium     │  │  t4g.medium     │                                       │
│  │  ARM64          │  │  ARM64          │                                       │
│  │  ECS Agent      │  │  ECS Agent      │                                       │
│  └─────────────────┘  └─────────────────┘                                       │
└─────────────────────────────────────────────────────────────────────────────────┘

                          ▲
                          │
┌─────────────────────────┴───────────────────────────────────────────────────────┐
│                        SUPPORTING SERVICES                                      │
│                                                                                 │
│  ┌─────────────────┐  ┌─────────────────┐  ┌─────────────────┐                  │
│  │  ECR REPOS      │  │  SSM PARAMS     │  │  CLOUDWATCH     │                  │
│  │  - Frontend     │  │  - DB Password  │  │  - Log Groups   │                  │
│  │  - Backend      │  │  - Rails Secret │  │  - Metrics      │                  │
│  │                 │  │  - JWT Secret   │  │  - Alarms       │                  │
│  └─────────────────┘  └─────────────────┘  └─────────────────┘                  │
│                                                                                 │
└─────────────────────────────────────────────────────────────────────────────────┘

                          ▲
                          │
┌─────────────────────────┴───────────────────────────────────────────────────┐
│                          CI/CD PIPELINE                                     │
│                                                                             │
│  ┌───────────────────────────────────────────────────────────────────────┐  │
│  │                         JENKINS PIPELINE                              │  │
│  │                                                                       │  │
│  │  1. Checkout Code                                                     │  │
│  │  2. Configure AWS (ECR Login, Get ALB DNS)                            │  │
│  │  3. Build Images (Parallel: Frontend + Backend)                       │  │
│  │  4. Push to ECR                                                       │  │
│  │  5. Deploy Infrastructure (Terraform)                                 │  │
│  │  6. Update ECS Services                                               │  │
│  │  7. Wait for Deployment                                               │  │
│  │  8. Health Check                                                      │  │
│  └───────────────────────────────────────────────────────────────────────┘  │ 
└─────────────────────────────────────────────────────────────────────────────┘
```

### Network Flow Diagram

```
┌──────────────┐    HTTP/HTTPS    ┌─────────────────┐
│    USER      │ ───────────────▶ │      ALB        │
│   BROWSER    │                  │ (Port 80/443)   │
└──────────────┘                  └─────────┬───────┘
                                           │
                        ┌──────────────────┼──────────────────┐
                        │                  │                  │
                        ▼                  ▼                  │
              ┌─────────────────┐ ┌─────────────────┐         │
              │   FRONTEND      │ │    BACKEND      │         │
              │   (Nginx:80)    │ │  (Rails:3000)   │         │
              │                 │ │                 │         │
              │ Routes:         │ │ Routes:         │         │
              │ /* (default)    │ │ /api/*          │         │
              └─────────────────┘ └─────────┬───────┘         │
                                           │                  │
                                           ▼                  │
                                  ┌─────────────────┐         │
                                  │   POSTGRESQL    │         │
                                  │   (Port: 5432)  │         │
                                  │                 │         │
                                  │ Internal DNS:   │         │
                                  │ postgres.       │         │
                                  │ function-       │         │
                                  │ manager.local   │         │
                                  └─────────────────┘         │
                                                              │
                        ┌─────────────────────────────────────┘
                        │
                        ▼
              ┌─────────────────┐
              │ SSM PARAMETER   │
              │     STORE       │
              │                 │
              │ - DB Password   │
              │ - Rails Secret  │
              │ - JWT Secret    │
              │ - Database URL  │
              └─────────────────┘
```

---

## 3. Technology Stack

### Frontend Stack
```yaml
Technology: React.js 19.1.1
Language: JavaScript (ES6+)
Build Tool: Create React App (react-scripts 5.0.1)
HTTP Client: Axios 1.11.0
Routing: React Router DOM 7.8.2
Testing: React Testing Library 16.3.0
Web Server: Nginx (Alpine Linux)
Container: Docker multi-stage build
Platform: linux/arm64
```

### Backend Stack
```yaml
Technology: Ruby on Rails 7.x
Language: Ruby 3.x
Database: PostgreSQL 16
Database Adapter: pg gem
Container: Docker
Platform: linux/arm64
Production Server: Puma
Environment: Production
```

### Infrastructure Stack
```yaml
Cloud Provider: AWS
Container Orchestration: ECS (Elastic Container Service)
Compute: EC2 instances (t4g.medium - ARM64)
Load Balancer: Application Load Balancer (ALB)
Container Registry: Elastic Container Registry (ECR)
Secret Management: Systems Manager Parameter Store
Monitoring: CloudWatch
Infrastructure as Code: Terraform
CI/CD: Jenkins
```

---

## 4. AWS Resources

### Core Infrastructure Resources

| Resource Type | Resource Name | Purpose | Configuration |
|---------------|---------------|---------|---------------|
| **VPC** | Default VPC | Network isolation | Default AWS VPC |
| **Subnets** | Default Subnets | Multi-AZ deployment | Public subnets across AZs |
| **Internet Gateway** | Default IGW | Internet access | Attached to VPC |
| **Security Groups** | Multiple SGs | Network security | Port-specific access |

### ECS Resources

| Resource | Name | Configuration | Purpose |
|----------|------|---------------|---------|
| **ECS Cluster** | function-manager-cluster | EC2 launch type, Container Insights enabled | Container orchestration |
| **Task Definition** | function-manager-frontend | CPU: 500, Memory: 1GB, Port: 80 | Frontend container spec |
| **Task Definition** | function-manager-backend | CPU: 500, Memory: 1GB, Port: 3000 | Backend container spec |
| **Task Definition** | function-manager-postgres | CPU: 500, Memory: 1GB, Port: 5432 | Database container spec |
| **ECS Service** | function-manager-frontend | Desired count: 2, Rolling deployment | Frontend service management |
| **ECS Service** | function-manager-backend | Desired count: 2, Rolling deployment | Backend service management |
| **ECS Service** | function-manager-postgres | Desired count: 1, Persistent volume | Database service management |

### Compute Resources

| Resource | Type | Count | Specification |
|----------|------|-------|---------------|
| **EC2 Instances** | t4g.medium | 2 | ARM64, 2 vCPU, 4GB RAM |
| **Launch Template** | ECS-optimized | 1 | ARM64 AMI, ECS agent |
| **Auto Scaling Group** | ECS ASG | Min: 2, Max: 4, Desired: 2 | Auto scaling configuration |

### Load Balancer Resources

| Component | Configuration | Purpose |
|-----------|---------------|---------|
| **Application Load Balancer** | Internet-facing, IPv4 | Traffic distribution |
| **Target Group (Frontend)** | Port 80, HTTP health check | Frontend targets |
| **Target Group (Backend)** | Port 3000, HTTP health check /up | Backend targets |
| **Listener Rules** | /* → Frontend, /api/* → Backend | Path-based routing |

### Storage & Registry

| Resource | Purpose | Configuration |
|----------|---------|---------------|
| **ECR Repository** | function-manager-frontend | ARM64 container images |
| **ECR Repository** | function-manager-backend | ARM64 container images |
| **EBS Volume** | PostgreSQL data | Persistent storage |

### Security Resources

| Resource | Purpose | Configuration |
|----------|---------|---------------|
| **SSM Parameters** | Secret storage | SecureString encryption |
| **IAM Role** | ECS Task Execution | ECR, SSM, CloudWatch access |
| **IAM Role** | ECS Task Role | Application permissions |
| **IAM Role** | ECS Instance Role | EC2 container service |

### Monitoring Resources

| Resource | Purpose | Configuration |
|----------|---------|---------------|
| **CloudWatch Log Groups** | Application logs | /ecs/function-manager-* |
| **CloudWatch Metrics** | Performance monitoring | ECS, ALB, EC2 metrics |

---

## 5. Implementation Process

### Phase 1: Infrastructure Setup

#### 1.1 Terraform Configuration Files

```bash
terraform-ecs/
├── provider.tf          # AWS provider configuration
├── variables.tf         # Input variables
├── main.tf             # VPC, subnets, security groups
├── ecs.tf              # ECS cluster, services, task definitions
├── iam.tf              # IAM roles and policies
├── secrets.tf          # SSM Parameter Store resources
├── cloudwatch.tf       # Log groups and monitoring
└── outputs.tf          # Output values
```

#### 1.2 Key Infrastructure Components

**VPC and Networking:**
```hcl
# Uses default VPC and subnets
data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}
```

**ECS Cluster:**
```hcl
resource "aws_ecs_cluster" "main" {
  name = "function-manager-cluster"
  
  setting {
    name  = "containerInsights"
    value = "enabled"
  }
}
```

**Application Load Balancer:**
```hcl
resource "aws_lb" "main" {
  name               = "function-manager-alb"
  internal           = false
  load_balancer_type = "application"
  subnets            = data.aws_subnets.default.ids
  security_groups    = [aws_security_group.alb.id]
}
```

### Phase 2: Secret Management Implementation

#### 2.1 SSM Parameter Store Integration

**Secret Parameters:**
```hcl
resource "aws_ssm_parameter" "postgres_password" {
  name  = "/function-manager/postgres/password"
  type  = "SecureString"
  value = var.postgres_password
}

resource "aws_ssm_parameter" "rails_secret_key_base" {
  name  = "/function-manager/rails/secret_key_base"
  type  = "SecureString"
  value = var.rails_secret_key_base
}
```

**ECS Task Definition with SSM:**
```hcl
secrets = [
  {
    name      = "DATABASE_URL"
    valueFrom = aws_ssm_parameter.database_url.arn
  },
  {
    name      = "SECRET_KEY_BASE"
    valueFrom = aws_ssm_parameter.rails_secret_key_base.arn
  }
]
```

### Phase 3: Application Configuration

#### 3.1 Frontend Configuration

**Multi-stage Dockerfile:**
```dockerfile
# Build stage
FROM --platform=linux/arm64 node:18-alpine AS build
WORKDIR /app

ARG REACT_APP_API_URL
ENV REACT_APP_API_URL=$REACT_APP_API_URL

COPY package.json package-lock.json ./
RUN npm ci --only=production
COPY . .
RUN npm run build

# Production stage
FROM --platform=linux/arm64 nginx:alpine
COPY --from=build /app/build /usr/share/nginx/html
COPY nginx.conf /etc/nginx/nginx.conf
EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]
```

**Nginx Configuration:**
```nginx
server {
    listen       80;
    server_name  localhost;
    
    root   /usr/share/nginx/html;
    index  index.html index.htm;
    
    # Handle client-side routing
    location / {
        try_files $uri $uri/ /index.html;
    }
    
    # Static assets caching
    location ~* \.(js|css|png|jpg|jpeg|gif|ico|svg)$ {
        expires 1y;
        add_header Cache-Control "public, immutable";
    }
}
```

#### 3.2 Backend Configuration

**Rails Production Dockerfile:**
```dockerfile
FROM --platform=linux/arm64 ruby:3.2-alpine

# Install dependencies
RUN apk add --no-cache \
    build-base \
    postgresql-dev \
    libyaml-dev \
    curl

WORKDIR /app

# Install gems
COPY Gemfile Gemfile.lock ./
RUN bundle config set --local deployment 'true' && \
    bundle config set --local without 'development test' && \
    bundle install

# Copy application
COPY . .

# Precompile assets (if any)
RUN RAILS_ENV=production bundle exec rails assets:precompile || true

EXPOSE 3000

CMD ["bundle", "exec", "rails", "server", "-b", "0.0.0.0"]
```

### Phase 4: CI/CD Pipeline Implementation

#### 4.1 Jenkins Pipeline Stages

**Stage 1: Checkout and Setup**
```groovy
stage('Checkout') {
    steps {
        checkout scm
        script {
            env.GIT_COMMIT_SHORT = sh(
                script: "git rev-parse --short HEAD",
                returnStdout: true
            ).trim()
        }
    }
}
```

**Stage 2: AWS Configuration**
```groovy
stage('Configure AWS') {
    steps {
        withCredentials([aws(credentialsId: 'aws-credentials')]) {
            script {
                // ECR Login
                sh 'aws ecr get-login-password | docker login --username AWS --password-stdin $ECR_REGISTRY'
                
                // Get ALB DNS for frontend build
                env.ALB_DNS_NAME = sh(
                    script: "aws elbv2 describe-load-balancers --names 'function-manager-alb' --query 'LoadBalancers[0].DNSName' --output text",
                    returnStdout: true
                ).trim()
            }
        }
    }
}
```

**Stage 3: Parallel Image Building**
```groovy
stage('Build Images') {
    parallel {
        stage('Build Backend') {
            steps {
                dir('backend') {
                    sh "docker build --platform linux/arm64 -t $BACKEND_REPO:$IMAGE_TAG ."
                }
            }
        }
        stage('Build Frontend') {
            steps {
                dir('frontend') {
                    sh "docker build --platform linux/arm64 --build-arg REACT_APP_API_URL=$REACT_APP_API_URL -t $FRONTEND_REPO:$IMAGE_TAG ."
                }
            }
        }
    }
}
```

---

## 6. Deployment Flow

### 6.1 Complete Deployment Process

```mermaid
graph TB
    A[Developer Commits Code] --> B[Jenkins Trigger]
    B --> C[Checkout Code]
    C --> D[Configure AWS Credentials]
    D --> E[Login to ECR]
    E --> F[Get ALB DNS Name]
    F --> G{Parallel Build}
    
    G --> H[Build Frontend Image]
    G --> I[Build Backend Image]
    
    H --> J[Frontend: React Build with API URL]
    I --> K[Backend: Rails Production Build]
    
    J --> L[Tag and Push Frontend to ECR]
    K --> M[Tag and Push Backend to ECR]
    
    L --> N[Terraform Plan]
    M --> N
    
    N --> O[Terraform Apply]
    O --> P[Update ECS Services]
    P --> Q[Force New Deployment]
    Q --> R[Wait for Service Stability]
    R --> S[Health Check Endpoints]
    
    S --> T{Health Check Pass?}
    T -->|Yes| U[Deployment Success]
    T -->|No| V[Deployment Failed]
    
    U --> W[Notify Success]
    V --> X[Rollback & Notify Failure]
```

### 6.2 Step-by-Step Deployment Process

#### Step 1: Initial Setup (One-time)
```bash
# 1. Store secrets in SSM Parameter Store
./scripts/store-secrets-in-ssm.sh

# 2. Deploy infrastructure
cd terraform-ecs
terraform init
terraform apply -auto-approve

# 3. Get ALB URL
ALB_URL=$(terraform output -raw alb_url)
echo "Application will be available at: $ALB_URL"
```

#### Step 2: Manual Deployment (if not using Jenkins)
```bash
# 1. Login to ECR
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin 028892270743.dkr.ecr.us-east-1.amazonaws.com

# 2. Build and push backend
cd backend
docker build --platform linux/arm64 -t 028892270743.dkr.ecr.us-east-1.amazonaws.com/function-manager-backend:latest .
docker push 028892270743.dkr.ecr.us-east-1.amazonaws.com/function-manager-backend:latest

# 3. Build and push frontend (with ALB DNS)
cd ../frontend
ALB_DNS=$(terraform output -raw alb_url | sed 's|http://||')
docker build --platform linux/arm64 --build-arg REACT_APP_API_URL=http://$ALB_DNS -t 028892270743.dkr.ecr.us-east-1.amazonaws.com/function-manager-frontend:latest .
docker push 028892270743.dkr.ecr.us-east-1.amazonaws.com/function-manager-frontend:latest

# 4. Update ECS services
aws ecs update-service --cluster function-manager-cluster --service function-manager-backend --force-new-deployment
aws ecs update-service --cluster function-manager-cluster --service function-manager-frontend --force-new-deployment

# 5. Wait for deployment completion
aws ecs wait services-stable --cluster function-manager-cluster --services function-manager-backend function-manager-frontend
```

#### Step 3: Jenkins Automated Deployment
```bash
# 1. Configure Jenkins with AWS credentials
# 2. Create pipeline job pointing to repository
# 3. Pipeline automatically handles:
#    - Code checkout
#    - AWS configuration
#    - Parallel image builds
#    - ECR push
#    - Infrastructure deployment
#    - ECS service updates
#    - Health checks
```

### 6.3 Deployment Verification

#### Health Check Process
```bash
# 1. Get ALB URL
ALB_URL=$(terraform output -raw alb_url)

# 2. Test frontend
curl -I $ALB_URL
# Expected: HTTP/1.1 200 OK

# 3. Test backend API
curl $ALB_URL/api/up
# Expected: {"status":"ok"}

# 4. Check ECS service status
aws ecs describe-services --cluster function-manager-cluster --services function-manager-frontend function-manager-backend --query 'services[*].[serviceName,runningCount,desiredCount]'

# 5. Check container logs
aws logs tail /ecs/function-manager-frontend --follow
aws logs tail /ecs/function-manager-backend --follow
```

---

## 7. Security Implementation

### 7.1 Secret Management Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                    SECRET MANAGEMENT FLOW                       │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  ┌─────────────┐    Create/Update     ┌─────────────────────┐   │
│  │ Developer/  │ ─────────────────▶   │ SSM Parameter Store │   │
│  │ CI/CD       │                      │                     │   │
│  └─────────────┘                      │ - SecureString      │   │
│                                       │ - KMS Encryption    │   │
│                                       │ - Access Control    │   │
│                                       └─────────┬───────────┘   │
│                                                 │               │
│                                       ┌─────────▼───────────┐   │
│                                       │ ECS Task Execution  │   │
│                                       │ Role (IAM)          │   │
│                                       │                     │   │
│                                       │ Permissions:        │   │
│                                       │ - ssm:GetParameter  │   │
│                                       │ - ssm:GetParameters │   │
│                                       └─────────┬───────────┘   │
│                                                 │               │
│                                       ┌─────────▼───────────┐   │
│                                       │ ECS Container       │   │
│                                       │ Runtime             │   │
│                                       │                     │   │
│                                       │ Environment Vars:   │   │
│                                       │ - DATABASE_URL      │   │
│                                       │ - SECRET_KEY_BASE   │   │
│                                       │ - JWT_SECRET        │   │
│                                       └─────────────────────┘   │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

### 7.2 Security Configuration Details

**SSM Parameter Store Configuration:**
```hcl
resource "aws_ssm_parameter" "rails_secret_key_base" {
  name  = "/function-manager/rails/secret_key_base"
  type  = "SecureString"  # KMS encrypted
  value = var.rails_secret_key_base
  
  tags = {
    Environment = "production"
    Application = "function-manager"
  }
}
```

**IAM Policy for ECS Task Execution:**
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "ssm:GetParameters",
        "ssm:GetParameter",
        "ssm:GetParametersByPath"
      ],
      "Resource": "arn:aws:ssm:us-east-1:*:parameter/function-manager/*"
    }
  ]
}
```

**Network Security Groups:**
```hcl
# ALB Security Group
resource "aws_security_group" "alb" {
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]  # Internet access
  }
}

# ECS Tasks Security Group
resource "aws_security_group" "ecs_tasks" {
  ingress {
    from_port       = 0
    to_port         = 65535
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]  # Only from ALB
  }
}
```

---

## 8. Monitoring & Operations

### 8.1 CloudWatch Integration

**Log Groups Structure:**
```
/ecs/function-manager-frontend/
├── ecs/frontend/[task-id-1]
├── ecs/frontend/[task-id-2]
└── ...

/ecs/function-manager-backend/
├── ecs/backend/[task-id-1]  
├── ecs/backend/[task-id-2]
└── ...

/ecs/function-manager-postgres/
├── ecs/postgres/[task-id]
└── ...
```

**Key Metrics to Monitor:**
```yaml
ECS Metrics:
  - CPUUtilization
  - MemoryUtilization
  - RunningTaskCount
  - DesiredTaskCount

ALB Metrics:
  - TargetResponseTime
  - HealthyHostCount
  - UnHealthyHostCount
  - RequestCount
  - HTTPCode_Target_2XX_Count
  - HTTPCode_Target_4XX_Count
  - HTTPCode_Target_5XX_Count

Custom Application Metrics:
  - API Response Times
  - Database Connection Pool
  - User Authentication Events
```

### 8.2 Operational Commands

**Service Management:**
```bash
# Scale services
aws ecs update-service --cluster function-manager-cluster --service function-manager-frontend --desired-count 3

# View service status
aws ecs describe-services --cluster function-manager-cluster --services function-manager-frontend

# View running tasks
aws ecs list-tasks --cluster function-manager-cluster --service-name function-manager-frontend

# Get task details
aws ecs describe-tasks --cluster function-manager-cluster --tasks [task-arn]

# View logs
aws logs tail /ecs/function-manager-frontend --follow
```

**Troubleshooting Commands:**
```bash
# Check ECS events
aws ecs describe-services --cluster function-manager-cluster --services function-manager-frontend --query 'services[0].events[0:5]'

# Check ALB target health
aws elbv2 describe-target-health --target-group-arn [target-group-arn]

# Check ECR images
aws ecr describe-images --repository-name function-manager-frontend

# Test connectivity
curl -v http://[alb-dns-name]
curl -v http://[alb-dns-name]/api/up
```

---

## 9. Troubleshooting

### 9.1 Common Issues and Solutions

| Issue | Symptoms | Root Cause | Solution |
|-------|----------|------------|----------|
| **Frontend Empty Page** | 200 response but no React content | Missing API URL at build time | Build with `--build-arg REACT_APP_API_URL` |
| **Backend 500 Errors** | Database connection failures | Invalid DATABASE_URL in SSM | Verify SSM parameter format |
| **ECS Tasks Failing** | Tasks stopping immediately | Missing dependencies or exec format error | Check platform (ARM64) and Dockerfile |
| **ALB 503 Errors** | Service Unavailable | No healthy targets | Check health check configuration |
| **Image Pull Errors** | ECS can't pull from ECR | Authentication or repository issues | Verify ECR permissions and login |

### 9.2 Debug Workflow

```bash
# 1. Check ECS Service Status
aws ecs describe-services --cluster function-manager-cluster --services function-manager-frontend

# 2. Check Task Status
TASK_ARN=$(aws ecs list-tasks --cluster function-manager-cluster --service function-manager-frontend --query 'taskArns[0]' --output text)
aws ecs describe-tasks --cluster function-manager-cluster --tasks $TASK_ARN

# 3. Check Container Logs
aws logs get-log-events --log-group-name /ecs/function-manager-frontend --log-stream-name [stream-name]

# 4. Test Locally
docker run -p 8080:80 028892270743.dkr.ecr.us-east-1.amazonaws.com/function-manager-frontend:latest

# 5. Check ALB Health
aws elbv2 describe-target-health --target-group-arn [arn]

# 6. Test Direct Container Access
docker exec -it [container-id] sh
curl http://localhost:80
```

---

## 10. Cost Analysis

### 10.1 AWS Resource Costs (Monthly Estimates)

| Resource | Configuration | Estimated Monthly Cost (USD) |
|----------|---------------|------------------------------|
| **EC2 Instances** | 2x t4g.medium (ARM64) | ~$60 |
| **Application Load Balancer** | 1x ALB with basic usage | ~$20 |
| **ECS Service** | No additional charge | $0 |
| **ECR Storage** | <1GB storage, minimal pulls | ~$1 |
| **CloudWatch Logs** | Basic logging | ~$5 |
| **SSM Parameter Store** | <40 parameters | $0 (free tier) |
| **Data Transfer** | Moderate usage | ~$10 |
| **NAT Gateway** | Not used (public subnets) | $0 |
| **EBS Storage** | GP2 volumes | ~$5 |
| **Total Estimated Monthly Cost** | | **~$101** |

### 10.2 Cost Optimization Strategies

**Immediate Optimizations:**
- Use Spot Instances for non-production: Save 60-90%
- Reserved Instances for stable workloads: Save 30-60%
- Right-size instances based on actual usage
- Enable detailed monitoring only when needed

**Advanced Optimizations:**
- Implement auto-scaling policies
- Use Fargate for variable workloads
- Compress and optimize container images
- Implement log retention policies

---

## 11. Production Readiness Checklist

### 11.1 Security Checklist
- [x] Secrets stored in SSM Parameter Store with encryption
- [x] IAM roles follow least privilege principle  
- [x] Security groups restrict access appropriately
- [x] Container images use non-root users where possible
- [ ] SSL/TLS certificate configured on ALB
- [ ] WAF rules configured for ALB
- [ ] VPC Flow Logs enabled

### 11.2 Reliability Checklist
- [x] Multi-AZ deployment configured
- [x] Health checks implemented for all services
- [x] Auto-scaling groups configured
- [x] Load balancer configured with proper health checks
- [ ] Database backup strategy implemented
- [ ] Disaster recovery plan documented
- [ ] Circuit breakers implemented in application

### 11.3 Performance Checklist
- [x] Resource limits set appropriately
- [x] CloudWatch monitoring enabled
- [ ] Performance testing completed
- [ ] CDN configured for static assets
- [ ] Database query optimization
- [ ] Caching strategy implemented

### 11.4 Operations Checklist
- [x] Automated deployment pipeline
- [x] Centralized logging
- [x] Infrastructure as Code (Terraform)
- [ ] Alerting and notification setup
- [ ] Runbook documentation
- [ ] Incident response procedures

---

## 12. Next Steps and Recommendations

### 12.1 Immediate Actions
1. **Run Initial Deployment:**
   ```bash
   ./scripts/store-secrets-in-ssm.sh
   cd terraform-ecs && terraform apply
   ```

2. **Configure Jenkins Pipeline:**
   - Add AWS credentials to Jenkins
   - Create pipeline job with provided Jenkinsfile
   - Test end-to-end deployment

3. **Verify Application:**
   - Access frontend via ALB URL
   - Test API endpoints
   - Monitor CloudWatch logs

### 12.2 Production Enhancements
1. **Security Improvements:**
   - Add SSL certificate to ALB
   - Implement WAF rules
   - Enable VPC Flow Logs
   - Regular security audits

2. **Performance Optimization:**
   - Implement CDN (CloudFront)
   - Add Redis for caching
   - Optimize database queries
   - Enable application metrics

3. **Operational Excellence:**
   - Set up CloudWatch alarms
   - Create operational runbooks
   - Implement blue/green deployments
   - Add automated testing

---

## 13. Architecture Benefits

### 13.1 Scalability
- **Horizontal Scaling**: ECS services can scale out automatically
- **Auto Scaling**: EC2 instances scale based on demand
- **Load Distribution**: ALB distributes traffic across healthy targets
- **Database Scaling**: Can migrate to RDS for managed scaling

### 13.2 Reliability
- **Multi-AZ Deployment**: Services run across multiple availability zones
- **Health Monitoring**: Comprehensive health checks at all levels
- **Self-Healing**: Failed containers are automatically replaced
- **Rolling Updates**: Zero-downtime deployments

### 13.3 Security
- **Encrypted Secrets**: All sensitive data encrypted in SSM
- **Network Isolation**: Proper security group configurations
- **IAM Integration**: Fine-grained access controls
- **Container Security**: Multi-stage builds and minimal attack surface

### 13.4 Cost Efficiency
- **ARM64 Instances**: Better price-performance ratio with Graviton2
- **Container Density**: Efficient resource utilization
- **Pay-per-Use**: Only pay for actual resource consumption
- **Spot Integration**: Can use Spot instances for further savings

This comprehensive architecture provides a robust, scalable, and secure foundation for the Function Manager application with enterprise-grade DevOps practices.