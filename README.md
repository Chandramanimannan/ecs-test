# ECS Function Manager

A full-stack web application deployed on AWS ECS using ARM64 architecture (t4g.medium instances). This project demonstrates a scalable containerized application with React frontend, Rails backend, and PostgreSQL database.

![Architecture](https://img.shields.io/badge/Architecture-ARM64-green)
![AWS](https://img.shields.io/badge/AWS-ECS-orange)
![Frontend](https://img.shields.io/badge/Frontend-React-blue)
![Backend](https://img.shields.io/badge/Backend-Rails-red)
![Database](https://img.shields.io/badge/Database-PostgreSQL-blue)

## 🏗️ Architecture Overview

```
Internet → ALB → ECS Cluster (t4g.medium ARM64) → Services
                    ├── Frontend (React + Nginx)
                    ├── Backend (Rails API)
                    └── PostgreSQL Database
```

## 🚀 Live Application

- **Frontend**: http://function-manager-alb-1501358601.us-east-1.elb.amazonaws.com
- **Backend API**: http://function-manager-alb-1501358601.us-east-1.elb.amazonaws.com/api
- **Health Check**: http://function-manager-alb-1501358601.us-east-1.elb.amazonaws.com/up

## 📋 Features

- **User Authentication**: Sign up, login, and dashboard
- **Responsive UI**: Modern React interface with custom styling
- **Production Ready**: Nginx-served React build with Rails API
- **ARM64 Optimized**: Running on AWS Graviton processors
- **Auto Scaling**: ECS with Application Load Balancer
- **Infrastructure as Code**: Complete Terraform deployment

---

## 🎯 Frontend (React)

### Technology Stack
- **React 19.1.1** with React Router
- **Production Build** served by Nginx
- **Custom CSS** with gradient themes
- **Axios** for API communication

### Project Structure
```
frontend/
├── public/           # Static assets
├── src/
│   ├── components/   # React components
│   │   ├── App.js
│   │   ├── Home.js
│   │   ├── Login.js
│   │   ├── Signup.js
│   │   └── Dashboard.js
│   ├── config.js     # API configuration
│   ├── index.css     # Global styles
│   └── index.js      # Application entry
├── Dockerfile        # Multi-stage build with Nginx
├── nginx.conf        # Nginx configuration
└── package.json      # Dependencies and scripts
```

### Key Features
- **Home Page**: Welcome screen with login/signup buttons
- **Authentication**: JWT-based user authentication
- **Dashboard**: Protected route showing user profile
- **Responsive Design**: Mobile-friendly interface

### API Configuration
```javascript
// src/config.js
const API_BASE_URL = process.env.REACT_APP_API_URL || window.location.origin + '/api';
```

### Docker Configuration
```dockerfile
# Multi-stage build for production
FROM --platform=linux/arm64 node:18-alpine AS build
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --only=production
COPY . .
RUN npm run build

FROM --platform=linux/arm64 nginx:alpine
COPY --from=build /app/build /usr/share/nginx/html
COPY nginx.conf /etc/nginx/nginx.conf
EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]
```

### Local Development
```bash
cd frontend
npm install
npm start
# Application available at http://localhost:3000
```

---

## ⚙️ Backend (Ruby on Rails)

### Technology Stack
- **Ruby 3.2** with Rails 8.0.2
- **PostgreSQL** database
- **JWT Authentication** with bcrypt
- **CORS** enabled for frontend communication

### Project Structure
```
backend/
├── app/
│   ├── controllers/
│   │   ├── application_controller.rb
│   │   ├── users_controller.rb
│   │   ├── auth_controller.rb
│   │   ├── health_controller.rb
│   │   └── api/              # Namespaced API controllers
│   │       ├── auth_controller.rb
│   │       ├── users_controller.rb
│   │       └── health_controller.rb
│   └── models/
│       └── user.rb
├── config/
│   ├── database.yml          # PostgreSQL configuration
│   └── routes.rb             # API routes
├── Dockerfile                # Production-ready container
└── Gemfile                   # Ruby dependencies
```

### API Endpoints

#### Authentication
- `POST /signup` - User registration
- `POST /login` - User authentication
- `GET /profile` - User profile (protected)

#### API Namespaced Routes
- `POST /api/signup` - User registration
- `POST /api/login` - User authentication  
- `GET /api/profile` - User profile (protected)
- `GET /api/up` - Health check

#### Health Check
- `GET /up` - Application health status

### Database Configuration
```yaml
# config/database.yml
production:
  primary:
    adapter: postgresql
    encoding: unicode
    pool: <%= ENV.fetch("RAILS_MAX_THREADS") { 5 } %>
    url: <%= ENV['DATABASE_URL'] %>
```

### Authentication Flow
1. User signs up → Creates account in PostgreSQL
2. User logs in → Returns JWT token
3. Protected routes → Validates JWT token
4. Dashboard → Shows user profile

### Docker Configuration
```dockerfile
FROM --platform=linux/arm64 ruby:3.2-slim
RUN apt-get update && apt-get install -y \
    build-essential libpq-dev postgresql-client libyaml-dev
WORKDIR /app
COPY Gemfile Gemfile.lock ./
RUN bundle install --without development test
COPY . .
EXPOSE 3000
CMD ["bundle", "exec", "rails", "server", "-b", "0.0.0.0", "-e", "production"]
```

### Local Development
```bash
cd backend
bundle install
rails db:create db:migrate
rails server
# API available at http://localhost:3000
```

---

## 🏗️ Infrastructure (Terraform)

### Technology Stack
- **Terraform** for Infrastructure as Code
- **AWS ECS** with EC2 launch type
- **Application Load Balancer** for traffic routing
- **Auto Scaling Group** with ARM64 instances
- **Service Discovery** for internal communication

### Project Structure
```
terraform-ecs/
├── main.tf              # VPC, ALB, Security Groups
├── ecs.tf               # ECS Cluster, Services, Task Definitions
├── iam.tf               # IAM roles and policies
├── cloudwatch.tf        # Monitoring and logging
├── variables.tf         # Configuration variables
├── outputs.tf           # Infrastructure outputs
└── provider.tf          # AWS provider configuration
```

### Infrastructure Components

#### Compute Resources
- **ECS Cluster**: `function-manager-cluster`
- **Instance Type**: `t4g.medium` (ARM64 Graviton processors)
- **Auto Scaling**: 2-4 instances based on demand
- **Container Resources**: 500 CPU units, 1GB RAM per container

#### Networking
- **Application Load Balancer**: Internet-facing
- **Target Groups**: Separate for frontend and backend
- **Security Groups**: Layered security model
- **Service Discovery**: Internal DNS resolution

#### Services
```hcl
# Frontend Service
resource "aws_ecs_service" "frontend" {
  name            = "function-manager-frontend"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.frontend.arn
  desired_count   = 2
  launch_type     = "EC2"
}

# Backend Service
resource "aws_ecs_service" "backend" {
  name            = "function-manager-backend"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.backend.arn
  desired_count   = 2
  launch_type     = "EC2"
}
```

#### Load Balancer Routing
```hcl
# Default route → Frontend
resource "aws_lb_listener" "main" {
  load_balancer_arn = aws_lb.main.arn
  port              = "80"
  protocol          = "HTTP"
  
  default_action {
    type             = "forward"
    target_group_arn = aws_ecs_target_group.frontend.arn
  }
}

# API routes → Backend
resource "aws_lb_listener_rule" "backend" {
  listener_arn = aws_lb_listener.main.arn
  priority     = 100
  
  condition {
    path_pattern {
      values = ["/api/*", "/up", "/login", "/signup", "/profile"]
    }
  }
  
  action {
    type             = "forward"
    target_group_arn = aws_ecs_target_group.backend.arn
  }
}
```

### Deployment Commands
```bash
cd terraform-ecs

# Initialize Terraform
terraform init

# Plan deployment
terraform plan

# Deploy infrastructure
terraform apply

# Get outputs
terraform output
```

### Key Configuration Variables
```hcl
variable "instance_type" {
  default = "t4g.medium"  # ARM64 Graviton processor
}

variable "frontend_cpu" {
  default = 500  # 0.5 vCPU
}

variable "frontend_memory" {
  default = 1024  # 1GB RAM
}

variable "backend_cpu" {
  default = 500  # 0.5 vCPU  
}

variable "backend_memory" {
  default = 1024  # 1GB RAM
}
```

---

## 🚀 Deployment Guide

### Prerequisites
- AWS Account with appropriate permissions
- Docker installed locally
- Terraform installed
- AWS CLI configured

### Step 1: Prepare Images
```bash
# Build and push backend
cd backend
docker build --platform linux/arm64 -t backend:arm64 .
docker tag backend:arm64 <ECR_URI>/function-manager-backend:latest
docker push <ECR_URI>/function-manager-backend:latest

# Build and push frontend  
cd frontend
docker build --platform linux/arm64 -t frontend:arm64 .
docker tag frontend:arm64 <ECR_URI>/function-manager-frontend:latest
docker push <ECR_URI>/function-manager-frontend:latest
```

### Step 2: Deploy Infrastructure
```bash
cd terraform-ecs
terraform init
terraform plan
terraform apply
```

### Step 3: Verify Deployment
```bash
# Check ECS services
aws ecs describe-services --cluster function-manager-cluster --services function-manager-backend function-manager-frontend

# Test application
curl http://<ALB_DNS_NAME>/up
curl http://<ALB_DNS_NAME>/
```

---

## 🔧 Configuration

### Environment Variables

#### Backend
```bash
DATABASE_URL=postgres://username:password@host:port/database
RAILS_ENV=production
SECRET_KEY_BASE=<generated_secret_key>
```

#### Frontend
```bash
REACT_APP_API_URL=http://<ALB_DNS_NAME>/api
```

### Resource Allocation
- **Frontend**: 500 CPU units, 1GB RAM
- **Backend**: 500 CPU units, 1GB RAM  
- **PostgreSQL**: 500 CPU units, 1GB RAM
- **Instance Type**: t4g.medium (2 vCPU, 4GB RAM)

---

## 🔍 Monitoring & Logging

### CloudWatch Integration
- **Log Groups**: Separate logs for each service
- **Metrics**: CPU, memory, and custom application metrics
- **Alarms**: Automated alerting for resource thresholds
- **Dashboard**: Centralized monitoring view

### Health Checks
- **ALB Health Check**: `/up` endpoint
- **Container Health Check**: Built into Docker containers
- **Service Health**: ECS service health monitoring

---

## 🛠️ Troubleshooting

### Common Issues

#### 1. Exec Format Error
**Problem**: Container fails with "exec format error"
**Solution**: Ensure Docker images are built with `--platform linux/arm64`

#### 2. Database Connection Issues
**Problem**: Rails cannot connect to PostgreSQL
**Solution**: Verify `DATABASE_URL` environment variable and security groups

#### 3. Frontend Not Loading
**Problem**: React app shows blank page
**Solution**: Check if nginx is serving static files correctly and JavaScript bundle is accessible

#### 4. API Calls Failing
**Problem**: Frontend cannot communicate with backend
**Solution**: Verify ALB listener rules and CORS configuration

### Debugging Commands
```bash
# Check ECS service status
aws ecs describe-services --cluster function-manager-cluster --services <service-name>

# View container logs
aws logs get-log-events --log-group-name /ecs/function-manager/<service>

# Check ALB target health
aws elbv2 describe-target-health --target-group-arn <target-group-arn>
```

---

## 📊 Performance & Scaling

### Auto Scaling Configuration
- **Min Instances**: 2
- **Max Instances**: 4  
- **Scaling Triggers**: CPU > 70%, Memory > 80%
- **Scale-out**: Add instances when demand increases
- **Scale-in**: Remove instances when demand decreases

### Load Testing
```bash
# Test frontend
ab -n 1000 -c 10 http://<ALB_DNS_NAME>/

# Test backend API
ab -n 1000 -c 10 http://<ALB_DNS_NAME>/up
```

---

## 🔐 Security

### Security Groups
- **ALB**: Allows HTTP (80) from internet
- **ECS Tasks**: Allows traffic only from ALB
- **Database**: Internal communication only

### Authentication
- **JWT Tokens**: Secure user authentication
- **bcrypt**: Password hashing
- **CORS**: Controlled cross-origin requests

### Best Practices
- No hardcoded credentials
- Environment-based configuration
- Least privilege IAM policies
- Regular security updates

---

## 🧪 Testing

### Frontend Testing
```bash
cd frontend
npm test
```

### Backend Testing
```bash
cd backend
bundle exec rspec
```

### Integration Testing
```bash
# Test complete flow
curl -X POST http://<ALB_DNS_NAME>/signup -d '{"email":"test@example.com","password":"password"}'
curl -X POST http://<ALB_DNS_NAME>/login -d '{"email":"test@example.com","password":"password"}'
```

---

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test thoroughly
5. Submit a pull request

---

## 📝 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

---

## 👨‍💻 Author

**Chandramani HAT**
- GitHub: [@chandramani-HAT](https://github.com/chandramani-HAT)
- Project: [ecs-test](https://github.com/chandramani-HAT/ecs-test)

---

## 🙏 Acknowledgments

- AWS ECS Documentation
- React and Rails Communities
- Terraform AWS Provider
- ARM64/Graviton Performance Optimization Guides

---

*Built with ❤️ using AWS ECS, React, Rails, and Terraform*