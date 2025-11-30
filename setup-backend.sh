#!/bin/bash
# Automated setup script for Terraform with S3 remote state

set -e  # Exit on error

echo "🚀 Starting Terraform infrastructure setup with S3 backend"
echo ""

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Step 1: Bootstrap (create S3 bucket and DynamoDB table)
echo -e "${YELLOW}📦 Step 1: Creating S3 bucket and DynamoDB table for state management${NC}"
cd bootstrap

if [ ! -d ".terraform" ]; then
    echo "Initializing bootstrap..."
    terraform init
fi

echo "Planning bootstrap infrastructure..."
terraform plan -out=bootstrap.tfplan

read -p "Apply bootstrap changes? (yes/no): " confirm
if [ "$confirm" != "yes" ]; then
    echo -e "${RED}❌ Aborted by user${NC}"
    exit 1
fi

terraform apply bootstrap.tfplan
rm bootstrap.tfplan

echo -e "${GREEN}✅ Bootstrap infrastructure created${NC}"
echo ""

# Get the backend configuration
BUCKET_NAME=$(terraform output -raw s3_bucket_name)
DYNAMODB_TABLE=$(terraform output -raw dynamodb_table_name)

echo -e "${GREEN}Backend configuration:${NC}"
echo "  Bucket: ${BUCKET_NAME}"
echo "  DynamoDB Table: ${DYNAMODB_TABLE}"
echo ""

cd ..

# Step 2: Add backend configuration to provider.tf
echo -e "${YELLOW}📝 Step 2: Updating provider.tf with backend configuration${NC}"

# Check if backend already exists
if grep -q "backend \"s3\"" provider.tf; then
    echo -e "${YELLOW}⚠️  Backend configuration already exists in provider.tf${NC}"
else
    # Create backup
    cp provider.tf provider.tf.backup
    
    # Add backend configuration after the opening terraform block
    sed -i '/terraform {/a\
  backend "s3" {\
    bucket         = "'"${BUCKET_NAME}"'"\
    key            = "jenkins/terraform.tfstate"\
    region         = "us-east-1"\
    encrypt        = true\
    dynamodb_table = "'"${DYNAMODB_TABLE}"'"\
    profile        = "terraform-user"\
  }\
' provider.tf
    
    echo -e "${GREEN}✅ Backend configuration added to provider.tf${NC}"
fi

echo ""

# Step 3: Initialize main infrastructure with S3 backend
echo -e "${YELLOW}🔧 Step 3: Initializing main infrastructure with S3 backend${NC}"
terraform init

echo ""
echo -e "${GREEN}✅ Setup complete!${NC}"
echo ""
echo "Next steps:"
echo "  1. Review your configuration: terraform plan"
echo "  2. Apply the infrastructure: terraform apply"
echo ""
echo "Your Terraform state will be stored in: s3://${BUCKET_NAME}/jenkins/terraform.tfstate"
