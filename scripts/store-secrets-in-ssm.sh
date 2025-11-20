#!/bin/bash

# Script to store secrets in AWS SSM Parameter Store
# Usage: ./scripts/store-secrets-in-ssm.sh

PROJECT_NAME="function-manager"
AWS_REGION="us-east-1"

echo "Storing secrets in AWS SSM Parameter Store for project: $PROJECT_NAME"

# Generate new secrets if needed
echo "Generating new secrets..."
RAILS_SECRET=$(openssl rand -hex 64)
JWT_SECRET=$(openssl rand -hex 32)
POSTGRES_PASSWORD="$(openssl rand -base64 32)"

echo "Generated new secrets. You can use these or provide your own values."

# Store PostgreSQL password
echo "Storing PostgreSQL password..."
aws ssm put-parameter \
    --name "/$PROJECT_NAME/postgres/password" \
    --value "$POSTGRES_PASSWORD" \
    --type "SecureString" \
    --overwrite \
    --region $AWS_REGION

# Store Rails SECRET_KEY_BASE
echo "Storing Rails SECRET_KEY_BASE..."
aws ssm put-parameter \
    --name "/$PROJECT_NAME/rails/secret_key_base" \
    --value "$RAILS_SECRET" \
    --type "SecureString" \
    --overwrite \
    --region $AWS_REGION

# Store JWT secret
echo "Storing JWT secret..."
aws ssm put-parameter \
    --name "/$PROJECT_NAME/auth/jwt_secret" \
    --value "$JWT_SECRET" \
    --type "SecureString" \
    --overwrite \
    --region $AWS_REGION

# The DATABASE_URL and frontend API URL will be managed by Terraform
# since they depend on infrastructure resources

echo "Secrets stored successfully in SSM Parameter Store!"
echo ""
echo "Parameters created:"
echo "- /$PROJECT_NAME/postgres/password"
echo "- /$PROJECT_NAME/rails/secret_key_base"
echo "- /$PROJECT_NAME/auth/jwt_secret"
echo ""
echo "Note: DATABASE_URL and frontend API URL will be created by Terraform."
echo ""
echo "To verify the parameters were created:"
echo "aws ssm describe-parameters --region $AWS_REGION --parameter-filters Key=Name,Values=/$PROJECT_NAME"
echo ""
echo "To retrieve a parameter value (be careful with secrets):"
echo "aws ssm get-parameter --name /$PROJECT_NAME/postgres/password --with-decryption --region $AWS_REGION"

# Optional: Update Terraform variables
echo ""
echo "To use these secrets in Terraform, update your terraform.tfvars or set environment variables:"
echo "export TF_VAR_postgres_password=\"$POSTGRES_PASSWORD\""
echo "export TF_VAR_rails_secret_key_base=\"$RAILS_SECRET\""
echo "export TF_VAR_jwt_secret=\"$JWT_SECRET\""