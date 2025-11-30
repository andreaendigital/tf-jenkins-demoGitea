# 🔐 COMPLETE GUIDE: AWS Security Configuration

## 📋 Execution Order

Follow these steps **IN ORDER** before running `terraform init`:

---

## STEP 1: Verify your terraform-user in AWS ✅

### 1.1 Verify AWS CLI is configured

```bash
aws sts get-caller-identity --profile terraform-user
```

**Expected output:**

```json
{
  "UserId": "AIDAXXXXXXXXXXXXX",
  "Account": "123456789012",
  "Arn": "arn:aws:iam::123456789012:user/terraform-user"
}
```

If it fails, run:

```bash
aws configure --profile terraform-user
```

---

## STEP 2: Add SSM permissions to terraform-user 🔑

Your user needs permissions to **read** parameters from SSM Parameter Store.

### 2.1 Go to AWS Console

1. Open [AWS Console](https://console.aws.amazon.com/)
2. Go to **IAM** → **Users** → **terraform-user**
3. Click **Add permissions** → **Create inline policy**

### 2.2 Create the policy

Click on **JSON** tab and paste:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "JenkinsSSMReadAccess",
      "Effect": "Allow",
      "Action": [
        "ssm:GetParameter",
        "ssm:GetParameters",
        "ssm:DescribeParameters"
      ],
      "Resource": ["arn:aws:ssm:us-east-1:*:parameter/jenkins/*"]
    }
  ]
}
```

### 2.3 Name and create

- **Name**: `TerraformSSMPolicy` (or any name you prefer)
- Click **Create policy**

✅ **Verification**: On the terraform-user page you should see the new inline policy.

---

## STEP 3: Get your public IP 🌐

### Option A: From terminal

**Linux/Mac:**

```bash
curl https://api.ipify.org
```

**Windows PowerShell:**

```powershell
Invoke-WebRequest -Uri https://api.ipify.org | Select-Object -ExpandProperty Content
```

### Option B: From browser

Visit: https://whatismyipaddress.com

**📝 WRITE DOWN YOUR IP**: Example: `203.0.113.45`

---

## STEP 4: Create SSM parameter in AWS 🔐

### 4.1 Create parameter with your IP

```bash
# Replace 203.0.113.45 with YOUR actual IP from STEP 3
aws ssm put-parameter \
    --name "/jenkins/admin_ips" \
    --value "203.0.113.45/32" \
    --type "StringList" \
    --description "IP addresses allowed for SSH access to Jenkins EC2" \
    --region us-east-1 \
    --profile terraform-user
```

**Expected output:**

```json
{
  "Version": 1,
  "Tier": "Standard"
}
```

### 4.2 Verify it was created successfully

```bash
aws ssm get-parameter \
    --name "/jenkins/admin_ips" \
    --region us-east-1 \
    --profile terraform-user
```

**Expected output:**

```json
{
  "Parameter": {
    "Name": "/jenkins/admin_ips",
    "Type": "StringList",
    "Value": "203.0.113.45/32",
    "Version": 1,
    "LastModifiedDate": "2025-11-30T14:30:00.000000-03:00",
    "ARN": "arn:aws:ssm:us-east-1:123456789012:parameter/jenkins/admin_ips",
    "DataType": "text"
  }
}
```

✅ **IMPORTANT**: The `"Value"` field must show your IP with `/32` at the end.

---

## STEP 5 (OPTIONAL): Add your teammate's IP 👥

If working in a team, your teammate should do STEP 3 (get their IP) and then **YOU** run:

```bash
# Example: Your IP is 203.0.113.45 and teammate's is 198.51.100.78
aws ssm put-parameter \
    --name "/jenkins/admin_ips" \
    --value "203.0.113.45/32,198.51.100.78/32" \
    --type "StringList" \
    --description "IP addresses allowed for SSH access to Jenkins EC2" \
    --region us-east-1 \
    --profile terraform-user \
    --overwrite
```

⚠️ **IMPORTANT**:

- IPs are separated by comma **WITHOUT SPACES**
- Each IP must end with `/32`
- Use `--overwrite` to update existing parameter

### Verify added IPs:

```bash
aws ssm get-parameter \
    --name "/jenkins/admin_ips" \
    --region us-east-1 \
    --profile terraform-user
```

You should see both IPs in `"Value"`: `"203.0.113.45/32,198.51.100.78/32"`

---

## STEP 6: Verify Terraform configuration 🚀

### 6.1 Verify terraform.tfvars does NOT have hardcoded IPs

```bash
cd /c/Users/Andrea/Documents/softserve/TF-JENKINS-DEMOGITEA
cat terraform.tfvars | grep -i admin
```

**SHOULD RETURN NOTHING**. If something like `admin_ips` appears, delete it from the file.

### 6.2 (Optional) Create local configuration for testing

If you want to test without SSM first:

```bash
cp terraform.tfvars.local.example terraform.tfvars.local
```

Edit `terraform.tfvars.local`:

```hcl
use_ssm_for_admin_ips = false
admin_ips_fallback = ["203.0.113.45/32"]  # YOUR IP here
```

---

## STEP 7: Run Terraform 🎯

Now you can initialize and deploy:

```bash
# Initialize Terraform
terraform init

# See what will be created
terraform plan

# If everything looks good, apply
terraform apply
```

During `terraform plan`, you should see Terraform reading IPs from SSM correctly:

```
data.aws_ssm_parameter.admin_ips[0]: Reading...
data.aws_ssm_parameter.admin_ips[0]: Read complete after 0s
```

---

## 🔍 Troubleshooting

### Error: "Parameter /jenkins/admin_ips not found"

**Cause**: Parameter doesn't exist in SSM.

**Solution**: Run STEP 4 again.

---

### Error: "AccessDeniedException when calling GetParameter"

**Cause**: terraform-user doesn't have SSM read permissions.

**Solution**:

1. Verify STEP 2
2. Ensure policy is attached to the user
3. Wait 1-2 minutes for permissions to propagate

---

### Error: "Invalid IP format"

**Cause**: IP is not in correct CIDR format.

**Solution**:

- Each IP must end with `/32`
- Correct example: `203.0.113.45/32`
- Incorrect example: `203.0.113.45` or `203.0.113.45/24`

---

### My IP changed, how do I update it?

If your IP changed (mobile connection, network change, etc.):

```bash
# 1. Get new IP
curl https://api.ipify.org

# 2. Update parameter
aws ssm put-parameter \
    --name "/jenkins/admin_ips" \
    --value "NEW_IP/32" \
    --type "StringList" \
    --region us-east-1 \
    --profile terraform-user \
    --overwrite

# 3. Re-apply Terraform (updates Security Group)
terraform apply
```

---

## 📊 Summary of what you configured

| Component                    | Configuration        | Purpose                                   |
| ---------------------------- | -------------------- | ----------------------------------------- |
| **SSM Parameter**            | `/jenkins/admin_ips` | Stores authorized IPs for SSH             |
| **IAM Policy**               | `TerraformSSMPolicy` | Allows Terraform to read the parameter    |
| **Security Group (SSH)**     | Reads IPs from SSM   | Only authorized IPs can SSH               |
| **Security Group (Jenkins)** | ALB only             | Port 8080 only accessible via ALB         |
| **Security Group (ALB)**     | 0.0.0.0/0            | HTTP/HTTPS open to the world              |

---

## ✅ Final Checklist

Before running `terraform apply`, verify:

- [ ] `aws sts get-caller-identity --profile terraform-user` works
- [ ] terraform-user has `TerraformSSMPolicy` policy
- [ ] Parameter `/jenkins/admin_ips` exists in SSM (verify with `aws ssm get-parameter`)
- [ ] Your IP is in correct CIDR format (with `/32`)
- [ ] If working in a team, both IPs are in the parameter separated by comma without spaces
- [ ] File `terraform.tfvars` does NOT have hardcoded IPs

---

## 🎓 For Your Teammate

Send them this mini-guide:

```
1. Get your public IP: curl https://api.ipify.org
2. Send me your IP
3. I'll add it to the SSM parameter
4. Run: git pull
5. Run: terraform init && terraform plan
6. You should be able to SSH to EC2 with your key
```

---

## 🚀 Ready to deploy!

With everything configured, your security architecture will be:

```
Internet → ALB (any IP can access via HTTP/HTTPS)
            ↓
          EC2 Jenkins
            ↑ (port 8080 only from ALB)
            ↑ (SSH only from IPs in SSM Parameter Store)
```

**Much more secure than having everything open to 0.0.0.0/0!**
