#!/bin/bash
# Bootstrap script: Creates S3 bucket and DynamoDB table ONLY
# After this, manually run: terraform init

set -e  # Exit on error

echo "🚀 Creating S3 backend infrastructure (bucket + DynamoDB)"
echo ""

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Create S3 bucket and DynamoDB table
echo -e "${YELLOW}📦 Creating S3 bucket and DynamoDB table for state management${NC}"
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

echo -e "${GREEN}Backend resources created:${NC}"
echo "  S3 Bucket: ${BUCKET_NAME}"
echo "  DynamoDB Table: ${DYNAMODB_TABLE}"
echo ""

cd ..

echo -e "${YELLOW}📝 Next steps (manual):${NC}"
echo ""
echo "1. Add this backend configuration to provider.tf (inside terraform {} block):"
echo ""
echo -e "${GREEN}  backend \"s3\" {"
echo "    bucket         = \"${BUCKET_NAME}\""
echo "    key            = \"jenkins/terraform.tfstate\""
echo "    region         = \"us-east-1\""
echo "    encrypt        = true"
echo "    dynamodb_table = \"${DYNAMODB_TABLE}\""
echo "    profile        = \"terraform-user\""
echo -e "  }${NC}"
echo ""
echo "2. Then run: terraform init"
echo ""
