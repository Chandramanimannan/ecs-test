# Frontend ECS Deployment Issues and Solutions

## Common Issues and Solutions

### 1. Frontend Container Runs But React App Not Loading

**Symptoms:**
- Container starts successfully
- ALB health checks pass (200 response)
- Browser shows empty page or React root not loading
- No JavaScript errors in browser console

**Root Causes:**
- React build environment variables not properly configured
- Static files not being served correctly by nginx
- API URL mismatch between build-time and runtime
- Missing environment variables during build process

**Solution:**

#### A. Update Frontend Dockerfile to Accept Build Arguments
```dockerfile
# Build stage
FROM --platform=linux/arm64 node:18-alpine AS build
WORKDIR /app

# Accept build arguments for environment variables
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

#### B. Ensure API Configuration is Build-Time Aware
```javascript
// src/config.js
const API_BASE_URL = process.env.REACT_APP_API_URL || window.location.origin + '/api';
export default API_BASE_URL;
```

#### C. Build with Correct API URL
```bash
# When building locally or in CI/CD
docker build --build-arg REACT_APP_API_URL=http://your-alb-dns-name.com --platform linux/arm64 -t frontend .
```

### 2. Environment Variables Not Working at Runtime

**Issue:** 
React environment variables need to be available at **build time**, not runtime.

**Solution:**
- Move API URL configuration from ECS task definition to Docker build args
- Remove runtime environment variables from ECS task definition for frontend
- Use build-time configuration in Jenkins pipeline

### 3. Nginx Configuration Issues

**Common Problems:**
- Missing MIME types for static assets
- Improper routing for SPA (Single Page Application)
- CORS issues with API calls

**Solution - Optimized nginx.conf:**
```nginx
events {
    worker_connections 1024;
}

http {
    include       /etc/nginx/mime.types;
    default_type  application/octet-stream;
    
    sendfile        on;
    keepalive_timeout  65;
    
    server {
        listen       80;
        server_name  localhost;
        
        root   /usr/share/nginx/html;
        index  index.html index.htm;
        
        # Handle client-side routing - crucial for React Router
        location / {
            try_files $uri $uri/ /index.html;
        }
        
        # Static assets caching
        location ~* \.(js|css|png|jpg|jpeg|gif|ico|svg)$ {
            expires 1y;
            add_header Cache-Control "public, immutable";
        }
        
        # Health check endpoint
        location /health {
            access_log off;
            return 200 "healthy\n";
            add_header Content-Type text/plain;
        }
    }
}
```

### 4. ECS Task Definition Issues

**Problem:** Frontend task definition using runtime secrets instead of build-time configuration.

**Fixed Configuration:**
```json
{
  "name": "frontend",
  "image": "your-ecr-repo:latest",
  "essential": true,
  "portMappings": [
    {
      "containerPort": 80,
      "protocol": "tcp"
    }
  ],
  "environment": [],
  "secrets": [],
  "logConfiguration": {
    "logDriver": "awslogs",
    "options": {
      "awslogs-group": "/ecs/function-manager-frontend",
      "awslogs-region": "us-east-1",
      "awslogs-stream-prefix": "ecs"
    }
  }
}
```

### 5. Application Load Balancer Configuration

**Required Rules:**
1. **Frontend (default):** `/*` → Frontend target group (port 80)
2. **Backend API:** `/api/*` → Backend target group (port 3000)

**Health Checks:**
- Frontend: `HTTP:80/health` or `HTTP:80/`
- Backend: `HTTP:3000/up`

### 6. Debugging Steps

#### Check Container Logs
```bash
# Get running tasks
aws ecs list-tasks --cluster function-manager-cluster --service function-manager-frontend

# Get task logs
aws logs get-log-events \
  --log-group-name /ecs/function-manager-frontend \
  --log-stream-name ecs/frontend/TASK_ID
```

#### Test Container Locally
```bash
# Build and run locally
docker build --build-arg REACT_APP_API_URL=http://localhost -t frontend-test .
docker run -p 8080:80 frontend-test

# Test in browser
curl http://localhost:8080
```

#### Verify Static Files
```bash
# Exec into running container
docker exec -it CONTAINER_ID sh

# Check nginx content
ls -la /usr/share/nginx/html/
cat /etc/nginx/nginx.conf
```

### 7. Jenkins Pipeline Fixes

The updated Jenkins pipeline:
- Gets ALB DNS name before building frontend
- Passes API URL as build argument
- Builds both images in parallel
- Handles missing ALB gracefully

#### Key Pipeline Improvements:
```groovy
// Get ALB DNS for frontend build
env.ALB_DNS_NAME = sh(
    script: """
        aws elbv2 describe-load-balancers \\
            --names "${PROJECT_NAME}-alb" \\
            --query 'LoadBalancers[0].DNSName' \\
            --output text \\
            --region $AWS_DEFAULT_REGION 2>/dev/null || echo ''
    """,
    returnStdout: true
).trim()

// Build frontend with correct API URL
docker build \\
    --platform ${TARGET_PLATFORM} \\
    --build-arg REACT_APP_API_URL=${env.REACT_APP_API_URL} \\
    -t ${FRONTEND_REPO}:${LATEST_TAG} \\
    .
```

## Testing and Verification

### 1. Local Testing
```bash
# Test the build process
cd frontend
docker build --build-arg REACT_APP_API_URL=http://localhost --platform linux/arm64 -t frontend-local .
docker run -p 8080:80 frontend-local

# Verify content
curl -I http://localhost:8080
curl http://localhost:8080 | grep -i react
```

### 2. ECS Service Verification
```bash
# Check service status
aws ecs describe-services \
  --cluster function-manager-cluster \
  --services function-manager-frontend

# Check task health
aws ecs describe-tasks \
  --cluster function-manager-cluster \
  --tasks $(aws ecs list-tasks --cluster function-manager-cluster --service function-manager-frontend --query 'taskArns[0]' --output text)
```

### 3. End-to-End Testing
```bash
# Test ALB endpoints
ALB_URL=$(terraform output -raw alb_url)

# Test frontend
curl -s $ALB_URL | grep -i react

# Test backend API
curl -s $ALB_URL/api/up
```

## Summary

The main issues with frontend deployment were:
1. **Build-time vs Runtime configuration** - React needs env vars at build time
2. **Missing build arguments** - API URL wasn't passed during Docker build
3. **ECS task configuration** - Trying to set runtime env vars that should be build-time
4. **nginx configuration** - Needed proper SPA routing support

These fixes ensure the React app builds correctly with the proper API URL and serves static files correctly through nginx in the ECS environment.