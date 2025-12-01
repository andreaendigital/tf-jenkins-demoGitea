# Bootstrap Infrastructure

This module creates the S3 bucket and DynamoDB table required for Terraform remote state management.

## ⚠️ Run this ONCE before the main infrastructure

### Steps:

1. **Initialize and apply bootstrap:**

   ```bash
   cd bootstrap
   terraform init
   terraform plan
   terraform apply
   ```

2. **Copy the backend configuration:**

   ```bash
   terraform output backend_config
   ```

3. **Add the backend block to `../provider.tf`** (inside the `terraform {}` block)

4. **Initialize main infrastructure:**

   ```bash
   cd ..
   terraform init
   ```

5. **When Terraform asks "Do you want to copy existing state to the new backend?"**
   - Answer: `no` (there's no existing state yet)

## 🗑️ Cleanup (when destroying everything):

```bash
# 1. Destroy main infrastructure first
cd ..
terraform destroy

# 2. Remove backend configuration from provider.tf
# 3. Re-initialize with local backend
terraform init -migrate-state

# 4. Destroy bootstrap infrastructure
cd bootstrap
terraform destroy
```

## 📝 Notes:

- The bootstrap state file (`bootstrap/terraform.tfstate`) is stored **locally**
- Keep this file safe or commit it (it only contains bucket/table names, no secrets)
- The main infrastructure state will be stored in S3
