# Jenkins Infrastructure on AWS with Terraform

This repository provisions a Jenkins server on AWS using Terraform. It includes networking, security groups, key pair configuration, and an EC2 instance with Jenkins pre-installed.

---

## 🏗️ Architecture

- **VPC, Subnets, and Internet Gateway** are created if not provided.
- **Security Groups** allow access to port `22` (SSH) and `8080` (Jenkins).
- **EC2 Instance** runs Amazon Linux with Jenkins installed via `user_data`.
- **SSH Key Pair** is created for secure access.

[Internet] | [Load Balancer] (optional) | [Security Group: Jenkins] | [EC2 Instance: Jenkins Server] | [Key Pair: SSH Access]

---

## ⚡ Quick Start

### Prerequisites

1. **AWS Account** with appropriate permissions
2. **AWS CLI** configured with credentials (`aws configure`)
3. **Terraform** installed (v1.0+)
4. **SSH key pair** generated

### Step 1: Clone the repository

```bash
git clone https://github.com/andreaendigital/tf-jenkins-demoGitea
cd TF-JENKINS-DEMOGITEA
```

### Step 2: Configure AWS credentials

Make sure you have AWS credentials configured in `~/.aws/credentials` with a profile named `terraform-user`:

```ini
[terraform-user]
aws_access_key_id = YOUR_ACCESS_KEY
aws_secret_access_key = YOUR_SECRET_KEY
region = us-east-1
```

Or set environment variables:

```bash
export AWS_ACCESS_KEY_ID="your-access-key"
export AWS_SECRET_ACCESS_KEY="your-secret-key"
export AWS_DEFAULT_REGION="us-east-1"
```

### Step 3: Generate SSH key (if you don't have one)

```bash
# Generate a new SSH key pair
ssh-keygen -t rsa -b 4096 -f ~/.ssh/aws_ec2_terraform -N ""

# Get your public key (you'll need this for terraform.tfvars)
cat ~/.ssh/aws_ec2_terraform.pub
```

### Step 4: Configure Terraform variables

Update `terraform.tfvars` with your settings:

```hcl
# Required: Your SSH public key (copy from above command)
public_key = "ssh-rsa AAAAB3Nza... your-key-here"

# Optional: Update if using different region or AMI
ec2_ami_id = "ami-0157af9aea2eef346"  # Amazon Linux 2023 in us-east-1

# Optional: Customize VPC and subnet CIDRs if needed
vpc_cidr = "10.0.0.0/16"
cidr_public_subnet = ["10.0.1.0/24", "10.0.2.0/24"]
```

### Step 5: Initialize and deploy

```bash
# Initialize Terraform (downloads providers)
terraform init

# Preview changes
terraform plan

# Apply configuration (type 'yes' when prompted)
terraform apply

# Note: Deployment takes ~5-10 minutes
```

### Step 6: Access Jenkins

After deployment, get the connection details:

```bash
# Get Load Balancer DNS name
terraform output alb_dns_name

# Get EC2 public IP
terraform output jenkins_ec2_public_ip

# Get SSH connection string
terraform output jenkins_ssh_command
```

Access Jenkins UI:

```bash
# Via Load Balancer (recommended)
http://<alb-dns-name>

# Or direct EC2 access
http://<ec2-public-ip>:8080
```

### Step 7: Get Jenkins initial password

Connect via SSH and retrieve the initial admin password:

```bash
# Use the output from terraform output jenkins_ssh_command
ssh -i ~/.ssh/aws_ec2_terraform ec2-user@<jenkins_public_ip>

# Inside EC2, get the password
sudo cat /var/lib/jenkins/secrets/initialAdminPassword
```

Copy the password and paste it in the Jenkins UI to complete setup.

---

## 🧹 Cleanup

To destroy all resources:

```bash
terraform destroy
# Type 'yes' when prompted
```

---

## 🚀 Improvements

### Module Restructuring

The project has been restructured to follow Terraform best practices and improve maintainability:

**Previous Structure:**

```
TF-JENKINS-DEMOGITEA/
├── main.tf
├── networking/
│   └── main.tf
├── security-groups/
│   └── main.tf
├── jenkins/
│   └── main.tf
└── load-balancer/
    └── main.tf
```

**Current Structure:**

```
TF-JENKINS-DEMOGITEA/
├── main.tf
└── modules/
    ├── networking.tf
    ├── security-groups.tf
    ├── jenkins.tf
    ├── load-balancer.tf
    └── load-balancer-target-group.tf
```

**Benefits of the new structure:**

1. **Simplified Navigation**: All modules are in a single directory, making it easier to locate and manage files
2. **Descriptive Naming**: Files are named after their purpose (e.g., `networking.tf` instead of `networking/main.tf`)
3. **Reduced Redundancy**: Eliminates multiple files with the same name (`main.tf`) across different directories
4. **Industry Standard**: Aligns with Terraform community conventions for organizing simple modules
5. **Easier Maintenance**: Single-file modules are easier to review, update, and understand at a glance

This structure is ideal for modules that don't require multiple files (variables, outputs, etc.) and keeps the codebase clean and organized.
