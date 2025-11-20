variable "aws_region" {
  description = "AWS region for resources"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Name of the project"
  type        = string
  default     = "function-manager"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "production"
}

variable "cluster_name" {
  description = "ECS cluster name"
  type        = string
  default     = "function-manager-cluster"
}

variable "frontend_image_uri" {
  description = "Frontend ECR image URI"
  type        = string
  default     = "028892270743.dkr.ecr.us-east-1.amazonaws.com/function-manager-frontend:latest"
}

variable "backend_image_uri" {
  description = "Backend ECR image URI"
  type        = string
  default     = "028892270743.dkr.ecr.us-east-1.amazonaws.com/function-manager-backend:latest"
}

variable "postgres_image_uri" {
  description = "PostgreSQL image URI"
  type        = string
  default     = "postgres:16-alpine"
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t4g.medium"
}

variable "desired_capacity" {
  description = "Desired number of EC2 instances"
  type        = number
  default     = 2
}

variable "min_size" {
  description = "Minimum number of EC2 instances"
  type        = number
  default     = 2
}

variable "max_size" {
  description = "Maximum number of EC2 instances"
  type        = number
  default     = 4
}

variable "frontend_cpu" {
  description = "CPU units for frontend container"
  type        = number
  default     = 500
}

variable "frontend_memory" {
  description = "Memory for frontend container"
  type        = number
  default     = 1024
}

variable "backend_cpu" {
  description = "CPU units for backend container"
  type        = number
  default     = 500
}

variable "backend_memory" {
  description = "Memory for backend container"
  type        = number
  default     = 1024
}

variable "postgres_cpu" {
  description = "CPU units for postgres container"
  type        = number
  default     = 500
}

variable "postgres_memory" {
  description = "Memory for postgres container"
  type        = number
  default     = 1024
}

variable "postgres_db_name" {
  description = "PostgreSQL database name"
  type        = string
  default     = "postgres"
}

variable "postgres_username" {
  description = "PostgreSQL username"
  type        = string
  default     = "postgres"
}

variable "postgres_password" {
  description = "PostgreSQL password"
  type        = string
  sensitive   = true
  default     = "password"
}

variable "health_check_path" {
  description = "Health check path for backend"
  type        = string
  default     = "/up"
}

variable "container_port_frontend" {
  description = "Frontend container port"
  type        = number
  default     = 80
}

variable "container_port_backend" {
  description = "Backend container port"
  type        = number
  default     = 3000
}

variable "container_port_postgres" {
  description = "PostgreSQL container port"
  type        = number
  default     = 5432
}

# Secret management variables
variable "rails_secret_key_base" {
  description = "Rails SECRET_KEY_BASE for production"
  type        = string
  sensitive   = true
  # Generate with: rails secret or openssl rand -hex 64
  default     = "076a3156026aeaba16be613b65751acf077dae084951d44c17370902344d5ff94cda856c58c315503cde86fe04fc20942c88d8a6349bcd93518c122f4e1cf4be"
}

variable "jwt_secret" {
  description = "JWT secret for authentication"
  type        = string
  sensitive   = true
  # Generate with: openssl rand -hex 32
  default     = "c4a8c2f5e6d7b9a1234567890abcdef1234567890abcdef1234567890abcdef"
}
