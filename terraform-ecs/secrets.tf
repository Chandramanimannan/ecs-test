# SSM Parameter Store resources for secure secret management

# PostgreSQL password
resource "aws_ssm_parameter" "postgres_password" {
  name  = "/${var.project_name}/postgres/password"
  type  = "SecureString"
  value = var.postgres_password

  tags = {
    Name        = "${var.project_name}-postgres-password"
    Environment = var.environment
  }
}

# Rails SECRET_KEY_BASE
resource "aws_ssm_parameter" "rails_secret_key_base" {
  name  = "/${var.project_name}/rails/secret_key_base"
  type  = "SecureString"
  value = var.rails_secret_key_base

  tags = {
    Name        = "${var.project_name}-rails-secret"
    Environment = var.environment
  }
}

# Frontend API URL (can be non-secret, but managed centrally)
resource "aws_ssm_parameter" "frontend_api_url" {
  name  = "/${var.project_name}/frontend/api_url"
  type  = "String"
  value = "http://${aws_lb.main.dns_name}"

  tags = {
    Name        = "${var.project_name}-frontend-api-url"
    Environment = var.environment
  }

  depends_on = [aws_lb.main]
}

# JWT secret for authentication (if needed)
resource "aws_ssm_parameter" "jwt_secret" {
  name  = "/${var.project_name}/auth/jwt_secret"
  type  = "SecureString"
  value = var.jwt_secret

  tags = {
    Name        = "${var.project_name}-jwt-secret"
    Environment = var.environment
  }
}

# Database URL for Rails
resource "aws_ssm_parameter" "database_url" {
  name  = "/${var.project_name}/rails/database_url"
  type  = "SecureString"
  value = "postgres://${var.postgres_username}:${var.postgres_password}@postgres.${var.project_name}.local:${var.container_port_postgres}/${var.postgres_db_name}"

  tags = {
    Name        = "${var.project_name}-database-url"
    Environment = var.environment
  }
}