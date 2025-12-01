# Terraform Infrastructure with S3 Remote State

## 🏗️ Complete Setup (Automated)

### Option A: Automated setup (Recommended)

```bash
# Make script executable
chmod +x setup-backend.sh

# Run the setup script
./setup-backend.sh
```

This script will:

1. Create S3 bucket and DynamoDB table (bootstrap)
2. Update `provider.tf` with backend configuration
3. Initialize Terraform with S3 remote state

---

### Option B: Manual setup (Step by step)

#### Step 1: Create S3 bucket and DynamoDB table

```bash
cd bootstrap
terraform init
terraform plan
terraform apply
cd ..
```

#### Step 2: Add backend configuration to `provider.tf`

Add this inside the `terraform {}` block in `provider.tf`:

```hcl
backend "s3" {
  bucket         = "andrea-terraform-state-jenkins"  # From bootstrap output
  key            = "jenkins/terraform.tfstate"
  region         = "us-east-1"
  encrypt        = true
  dynamodb_table = "terraform-state-locks"            # From bootstrap output
  profile        = "terraform-user"
}
```

#### Step 3: Initialize main infrastructure

```bash
terraform init
terraform plan
terraform apply
```

---

## 📂 Project Structure

```
.
├── bootstrap/              # Bootstrap infrastructure (S3 + DynamoDB)
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   └── README.md
├── modules/                # Reusable modules
│   ├── alb-security-group.tf
│   ├── security-groups.tf
│   └── ...
├── main.tf                 # Main infrastructure (uses S3 backend)
├── provider.tf             # Provider and backend configuration
├── variables.tf
├── terraform.tfvars
└── setup-backend.sh        # Automated setup script
```

---

## 🔐 State Management

### Local State (Bootstrap)

- `bootstrap/terraform.tfstate` - Contains only bucket/table names
- **Safe to commit** (no sensitive data)

### Remote State (Main Infrastructure)

- Stored in: `s3://andrea-terraform-state-jenkins/jenkins/terraform.tfstate`
- **Encrypted at rest**
- **Versioned** (can rollback)
- **Locked** (prevents concurrent modifications)

---

## 🗑️ Cleanup

To destroy everything:

```bash
# 1. Destroy main infrastructure
terraform destroy

# 2. Remove backend from provider.tf (comment out or delete the backend block)

# 3. Re-initialize with local backend
terraform init -migrate-state

# 4. Destroy bootstrap infrastructure
cd bootstrap
terraform destroy
cd ..
```

---

## 🎯 Why This Approach?

| Aspect                 | Without S3 Backend                       | With S3 Backend   |
| ---------------------- | ---------------------------------------- | ----------------- |
| **State Location**     | Local file                               | S3 bucket         |
| **Team Collaboration** | ❌ Conflicts                             | ✅ Shared state   |
| **State Locking**      | ❌ No locks                              | ✅ DynamoDB locks |
| **Versioning**         | ❌ Manual backups                        | ✅ Automatic      |
| **Encryption**         | ❌ Plain text                            | ✅ Encrypted      |
| **Disaster Recovery**  | ❌ If file lost, infrastructure orphaned | ✅ State in S3    |

---

## 📝 Notes

- The bootstrap infrastructure uses **local state** (chicken-egg problem)
- The main infrastructure uses **S3 remote state**
- Keep the bootstrap state file safe (commit it or back it up)
- S3 versioning protects against accidental state corruption
