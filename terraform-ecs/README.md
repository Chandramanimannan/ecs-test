# ECS Function Manager Infrastructure

This Terraform configuration deploys a complete containerized application stack on AWS ECS with the following components:

## Architecture Overview

- **Frontend**: React application (port 3000)
- **Backend**: Rails API application (port 3000)
- **Database**: PostgreSQL with persistent EFS storage
- **Load Balancer**: Application Load Balancer (ALB)
- **Compute**: ECS cluster on EC2 instances (t4g.medium)
- **Monitoring**: CloudWatch logs, metrics, and alarms
- **Storage**: EFS for PostgreSQL data persistence

## Prerequisites

1. AWS CLI configured with appropriate credentials
2. Terraform >= 1.0 installed
3. Docker images already pushed to ECR:
   - `028892270743.dkr.ecr.us-east-1.amazonaws.com/function-manager-frontend:latest`
   - `028892270743.dkr.ecr.us-east-1.amazonaws.com/function-manager-backend:latest`

## Resource Allocation

### Container Resources
- **Frontend**: 512 CPU units, 1024 MB memory
- **Backend**: 1024 CPU units, 2048 MB memory
- **PostgreSQL**: 512 CPU units, 1024 MB memory

### EC2 Instances
- **Instance Type**: t4g.medium (ARM64)
- **Desired Capacity**: 2 instances
- **Min/Max**: 2-4 instances

## Deployment Instructions

1. **Navigate to the terraform directory**:
   ```bash
   cd terraform-ecs
   ```

2. **Initialize Terraform**:
   ```bash
   terraform init
   ```

3. **Review the plan**:
   ```bash
   terraform plan
   ```

4. **Deploy the infrastructure**:
   ```bash
   terraform apply
   ```

5. **Confirm deployment**:
   Type `yes` when prompted.

## Access URLs

After deployment, Terraform will output several URLs:

- **Frontend Application**: `http://<alb-dns-name>`
- **Backend Health Check** (Green Page): `http://<alb-dns-name>/up`
- **Backend API**: `http://<alb-dns-name>/api/*`
- **CloudWatch Dashboard**: Available in AWS Console

## Application Endpoints

### Frontend
- Main application: `http://<ALB_URL>`

### Backend API
- Health check (Green page): `http://<ALB_URL>/up`
- Auth endpoints: 
  - `http://<ALB_URL>/login`
  - `http://<ALB_URL>/signup`
  - `http://<ALB_URL>/profile`

## Monitoring & Logging

### CloudWatch Log Groups
- `/ecs/function-manager/frontend`
- `/ecs/function-manager/backend`
- `/ecs/function-manager/postgres`

### CloudWatch Alarms
- Service running count < 1 (triggers alert)
- CPU utilization > 80%
- Memory utilization > 80%
- ALB response time > 5 seconds
- ALB 4xx errors > 10 in 5 minutes
- ALB 5xx errors > 5 in 5 minutes

### CloudWatch Dashboard
Provides real-time monitoring of:
- ECS service CPU/Memory utilization
- ALB request count and response times
- Error rates

## Security Groups

1. **ALB Security Group**: Allows HTTP (80) and HTTPS (443) from internet
2. **ECS Tasks Security Group**: Allows traffic from ALB and internal communication
3. **ECS Instances Security Group**: Allows traffic from tasks and SSH (22)
4. **EFS Security Group**: Allows NFS (2049) from ECS tasks

## Storage

### EFS Configuration
- **Performance Mode**: General Purpose
- **Throughput Mode**: Provisioned (20 MiB/s)
- **Encryption**: Enabled
- **Lifecycle Policy**: Transition to IA after 30 days
- **Mount Path**: `/var/lib/postgresql/data` in PostgreSQL container

## Service Discovery

PostgreSQL is accessible to backend containers via:
- **Hostname**: `postgres.function-manager.local`
- **Port**: 5432

## Customization

### Variables
You can customize the deployment by modifying variables:

```bash
# Example: Change instance type
terraform apply -var="instance_type=t4g.large"

# Example: Change desired capacity
terraform apply -var="desired_capacity=3"

# Example: Change PostgreSQL password
terraform apply -var="postgres_password=your-secure-password"
```

### Key Variables
- `instance_type`: EC2 instance type (default: t4g.medium)
- `desired_capacity`: Number of EC2 instances (default: 2)
- `frontend_cpu/memory`: Frontend container resources
- `backend_cpu/memory`: Backend container resources
- `postgres_cpu/memory`: PostgreSQL container resources

## Cleanup

To destroy all resources:

```bash
terraform destroy
```

**Warning**: This will delete all data including the EFS file system with PostgreSQL data.

## Troubleshooting

### Check ECS Services
```bash
aws ecs describe-services --cluster function-manager-cluster --services function-manager-frontend function-manager-backend function-manager-postgres
```

### View Container Logs
```bash
# Frontend logs
aws logs tail /ecs/function-manager/frontend --follow

# Backend logs
aws logs tail /ecs/function-manager/backend --follow

# PostgreSQL logs
aws logs tail /ecs/function-manager/postgres --follow
```

### Check ALB Health
```bash
aws elbv2 describe-target-health --target-group-arn <target-group-arn>
```

### Common Issues

1. **Containers not starting**: Check CloudWatch logs for container errors
2. **Health checks failing**: Verify security groups and container health
3. **Database connection issues**: Ensure PostgreSQL service is running and service discovery is working
4. **Image pull errors**: Verify ECR permissions and image availability

## Architecture Diagram

```
Internet
    ↓
Application Load Balancer
    ↓
ECS Cluster (EC2 instances)
    ├── Frontend Service (2 tasks)
    ├── Backend Service (2 tasks)
    └── PostgreSQL Service (1 task)
        └── EFS Storage
```

## Cost Estimation

Approximate monthly costs (us-east-1):
- 2x t4g.medium instances: ~$30
- Application Load Balancer: ~$20
- EFS storage: ~$10-30 (depending on usage)
- CloudWatch logs: ~$5-15
- **Total**: ~$65-95/month

## Support

For issues or questions:
1. Check CloudWatch logs and alarms
2. Review AWS ECS console for service status
3. Verify security groups and networking
4. Check ECR image availability
