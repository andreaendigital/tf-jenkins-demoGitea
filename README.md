# Jenkins Infrastructure on AWS with Terraform

This repository provisions a Jenkins server on AWS using Terraform. It includes networking, security groups, key pair configuration, and an EC2 instance with Jenkins pre-installed.

---

## 🏗️ Architecture

This infrastructure provisions a complete Jenkins CI/CD environment on AWS with high availability and security best practices.

### Architecture Diagram

```mermaid
graph TB
    subgraph Internet
        User[👤 User/Developer]
        Admin[🔑 Admin<br/>Authorized IP]
    end

    subgraph AWS["☁️ AWS Region: us-east-1"]
        subgraph VPC["VPC: jenkinsDemoGitea (10.0.0.0/16)"]
            IGW[🌐 Internet Gateway]

            subgraph AZ1["📍 Availability Zone: us-east-1a"]
                PubSub1["Public Subnet<br/>10.0.1.0/24"]
                PrivSub1["Private Subnet<br/>10.0.3.0/24"]
            end

            subgraph AZ2["📍 Availability Zone: us-east-1b"]
                PubSub2["Public Subnet<br/>10.0.2.0/24"]
                PrivSub2["Private Subnet<br/>10.0.4.0/24"]
            end

            ALB["⚖️ Application Load Balancer<br/>(HTTP/HTTPS Port 80/443)<br/>⚠️ Spans both AZs (AWS requirement)"]

            subgraph SecurityGroups["🔒 Security Groups (Defense-in-Depth)"]
                SGALB["SG-ALB<br/>(HTTP 80, HTTPS 443<br/>from 0.0.0.0/0)"]
                SGSSH["SG-SSH<br/>(SSH 22<br/>from Admin IPs only)"]
                SGJenkins["SG-Jenkins<br/>(Port 8080<br/>from ALB SG only)"]
            end

            EC2["🖥️ EC2 Instance<br/>Jenkins Server<br/>Amazon Linux 2023<br/>t3.small<br/>(Running in us-east-1a)"]
        end

        SSM["📦 SSM Parameter Store<br/>/jenkins/admin_ips"]
    end

    User -->|"HTTP (Port 80)"| ALB
    IGW -->|Routes traffic| ALB
    ALB -->|"Forwards to Port 8080"| EC2
    Admin -.->|"SSH (Port 22)<br/>(If IP authorized)"| EC2

    PubSub1 ---|Contains| ALB
    PubSub2 ---|Contains| ALB
    PubSub1 ---|Contains| EC2

    SGALB -->|Applied to| ALB
    SGSSH -->|Applied to| EC2
    SGJenkins -->|Applied to| EC2

    SSM -.->|"Reads admin IPs"| SGSSH

    style User fill:#e1f5ff,stroke:#01579b,stroke-width:2px
    style Admin fill:#ff6b6b,stroke:#c92a2a,stroke-width:3px
    style ALB fill:#ff9800,stroke:#e65100,stroke-width:2px
    style EC2 fill:#4caf50,stroke:#1b5e20,stroke-width:2px
    style VPC fill:#f5f5f5,stroke:#424242,stroke-width:2px
    style SGALB fill:#82ca9d,stroke:#2e7d32,stroke-width:2px
    style SGSSH fill:#ff6b6b,stroke:#c92a2a,stroke-width:2px
    style SGJenkins fill:#ffc658,stroke:#f57f17,stroke-width:2px
    style IGW fill:#03a9f4,stroke:#01579b,stroke-width:2px
    style SSM fill:#9c27b0,stroke:#6a1b9a,stroke-width:2px
    style SecurityGroups fill:#fff9c4,stroke:#f57f17,stroke-width:2px,stroke-dasharray: 5 5
```

### Key Components

- **VPC (10.0.0.0/16)**: Isolated network with public and private subnets across **two availability zones**
- **Multi-AZ Architecture**: Infrastructure spans **us-east-1a** and **us-east-1b** for high availability
  - **Public Subnets**: `10.0.1.0/24` (us-east-1a) and `10.0.2.0/24` (us-east-1b)
  - **Private Subnets**: `10.0.3.0/24` (us-east-1a) and `10.0.4.0/24` (us-east-1b)
- **Application Load Balancer**: Distributes HTTP traffic (port 80) to Jenkins on port 8080
  - **⚠️ Technical Requirement**: AWS Application Load Balancers **require at least 2 subnets in different Availability Zones**
  - This is a mandatory AWS architectural requirement for ALB high availability and fault tolerance
  - Even for development environments, this multi-AZ setup cannot be avoided when using ALB
- **EC2 Instance**: t3.small instance running Amazon Linux 2023 with Jenkins pre-installed
  - **Storage**: 20GB gp3 root volume (configured for Jenkins builds, artifacts, and plugins)
  - **SSH Key**: Uses local SSH key from `~/.ssh/id_rsa.pub` (key pair: `jenkins-key-gitea`)
- **Security Groups (Defense-in-Depth)**:
  - **SG-ALB**: Allows HTTP (80) and HTTPS (443) from internet (0.0.0.0/0) - applied to ALB
  - **SG-SSH**: Allows SSH (22) only from authorized admin IPs (configured via AWS SSM) - applied to EC2
  - **SG-Jenkins**: Allows port 8080 only from ALB Security Group (not from internet) - applied to EC2
- **AWS SSM Parameter Store**: Stores authorized admin IP addresses securely (`/jenkins/admin_ips`)
- **Internet Gateway**: Enables public internet access for the VPC

### 🏛️ Why Two Availability Zones?

**Technical Reason**: AWS Application Load Balancers have a **hard architectural requirement** that mandates deployment across at least 2 subnets in 2 different Availability Zones. This is not configurable and cannot be bypassed.

**AWS Rationale**:

- **High Availability**: If one AZ fails, the ALB continues serving traffic from the healthy AZ
- **Fault Tolerance**: AWS ensures load balancer nodes are distributed across multiple physical data centers
- **Service Level Agreement (SLA)**: Multi-AZ deployment is required for AWS's 99.99% availability guarantee
- **Automatic Failover**: ALB automatically removes unhealthy targets and routes traffic to healthy zones

**Cost Consideration**: While this requires additional networking resources (extra subnets, route table associations), the actual cost impact is minimal since:

- Subnets themselves are free (you only pay for resources within them)
- Route table associations are free
- You can still run a single EC2 instance (placed in one AZ) while the ALB spans both zones

**Alternative**: If you want to avoid multi-AZ requirements, you would need to use a **Network Load Balancer (NLB)** or **Classic Load Balancer**, but ALB is recommended for HTTP/HTTPS workloads due to better feature set (path-based routing, host-based routing, HTTP/2, WebSocket support).

### 🔐 Security Architecture

This project implements **defense-in-depth** security with multiple layers:

```
Internet (0.0.0.0/0)
    ↓
[ALB Security Group] ← HTTP/HTTPS allowed from anywhere
    ↓
Application Load Balancer
    ↓
[Jenkins Security Group] ← Port 8080 ONLY from ALB (not internet)
    ↓
EC2 Jenkins Instance
    ↑
[SSH Security Group] ← SSH ONLY from authorized admin IPs (SSM Parameter Store)
    ↑
Admin IPs only (configured in AWS SSM)
```

**Key Security Features:**

- ✅ **SSH restricted to admin IPs**: Only authorized administrators can SSH (stored securely in AWS SSM Parameter Store)
- ✅ **Jenkins not directly exposed**: Port 8080 only accepts traffic from ALB, not from internet
- ✅ **ALB as single entry point**: All web traffic goes through load balancer
- ✅ **No hardcoded IPs**: Sensitive IP addresses stored in AWS SSM or local config files (.gitignore)
- ✅ **IPv4 and IPv6 Support**: Security groups automatically detect and apply correct CIDR rules for both IP versions

---

## 🔧 Technical Decisions and Implementation Details

This section documents important technical decisions and solutions implemented during development.

### 🌐 IPv4/IPv6 Dual Stack Support

**Challenge**: Admin IP addresses can be either IPv4 or IPv6 depending on the ISP and network configuration.

**Solution**: Implemented dynamic security group rules that automatically detect IP version and apply appropriate CIDR notation.

**Implementation** (`modules/security-groups.tf`):

```terraform
# IPv4 SSH access
dynamic "ingress" {
  for_each = [for ip in var.admin_ips : ip if can(regex("^([0-9]{1,3}\\.){3}[0-9]{1,3}/[0-9]{1,2}$", ip))]
  content {
    description = "Allow SSH from authorized admin IPs (IPv4)"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [ingress.value]  # IPv4 uses cidr_blocks
  }
}

# IPv6 SSH access
dynamic "ingress" {
  for_each = [for ip in var.admin_ips : replace(ip, "/32", "/128") if can(regex(":", ip))]
  content {
    description      = "Allow SSH from authorized admin IPs (IPv6)"
    from_port        = 22
    to_port          = 22
    protocol         = "tcp"
    ipv6_cidr_blocks = [ingress.value]  # IPv6 uses ipv6_cidr_blocks
  }
}
```

**Key Features**:

- **Automatic Detection**: Uses regex to distinguish IPv4 (dots) from IPv6 (colons)
- **CIDR Normalization**: Converts incorrect IPv6 `/32` notation to `/128` (single host)
- **Separate Rules**: AWS requires IPv4 in `cidr_blocks`, IPv6 in `ipv6_cidr_blocks`
- **No Manual Configuration**: Works transparently with SSM Parameter Store values

**Example SSM Values**:

```bash
# IPv4 only
aws ssm put-parameter --name "/jenkins/admin_ips" --value "186.189.100.3/32"

# IPv6 only
aws ssm put-parameter --name "/jenkins/admin_ips" --value "2803:c180:f170:1261:8949:1b88:188b:874c/128"

# Both (comma-separated)
aws ssm put-parameter --name "/jenkins/admin_ips" --value "186.189.100.3/32,2803:c180:f170:1261:8949:1b88:188b:874c/128"
```

### 🔑 SSH Key Management

**Challenge**: Managing SSH keys securely without hardcoding them in version control, while ensuring portability across different operating systems and users.

**Solution**: Use Terraform's `pathexpand()` function to read SSH public key from the user's home directory, automatically adapting to any OS.

**Implementation** (`modules/jenkins.tf`):

```terraform
resource "aws_key_pair" "jenkinsDemoGitea_ec2_instance_public_key" {
  key_name   = "jenkins-key-gitea"

  # pathexpand() automatically resolves ~ to the correct home directory:
  # Windows: C:/Users/username/.ssh/id_rsa.pub
  # Linux:   /home/username/.ssh/id_rsa.pub
  # Mac:     /Users/username/.ssh/id_rsa.pub
  public_key = file(pathexpand("~/.ssh/id_rsa.pub"))
}
```

**Benefits**:

- ✅ **No sensitive data in git**: Public key never stored in `terraform.tfvars` or version control
- ✅ **Cross-platform compatibility**: Works on Windows, Linux, and macOS without code changes
- ✅ **Team flexibility**: Each developer uses their own SSH key automatically from standard location
- ✅ **Zero configuration**: No need to modify code when cloning the repository
- ✅ **Simpler configuration**: No need to copy/paste long SSH key strings

**How it works**: When any user runs `terraform apply`, Terraform reads their local SSH public key from the standard location in their home directory and uploads it to AWS as the key pair.

**Key Pair Name**: `jenkins-key-gitea` (avoids conflicts with other AWS key pairs like `aws_ec2_terraform`)

### 📦 Jenkins Installation Fix

**Problem**: Jenkins installation was failing during EC2 bootstrap with GPG key verification error:

```
The GPG keys listed for the "Jenkins-stable" repository are already installed but they are not correct for this package.
```

**Root Cause**: Jenkins updated their GPG signing key in 2023. The old key (`jenkins.io.key`) is deprecated and causes yum installation to abort.

**Solution**: Updated installer script to use the new 2023 GPG key.

**Change** (`jenkins-runner-script/jenkins-installer.sh`):

```bash
# ❌ Old (deprecated - causes installation failure)
sudo rpm --import https://pkg.jenkins.io/redhat-stable/jenkins.io.key

# ✅ New (current - works correctly)
sudo rpm --import https://pkg.jenkins.io/redhat-stable/jenkins.io-2023.key
```

**Impact**: Jenkins now installs successfully on first boot without manual intervention.

### 💾 EC2 Root Volume Configuration

**Decision**: Increase root volume from AWS default 8GB to 20GB.

**Rationale**:

- **Jenkins Workspace**: Build jobs require temporary disk space for compilation, testing, artifacts
- **Plugin Storage**: Jenkins plugins and their dependencies consume significant space over time
- **Log Files**: Build logs, system logs, and Jenkins logs accumulate
- **Docker Images** (if enabled): Docker layer caching requires substantial storage
- **Future Growth**: Prevents running out of space during critical builds

**Implementation** (`modules/jenkins.tf`):

```terraform
resource "aws_instance" "jenkinsDemoGitea_ec2_instance_ip" {
  # ... other configuration ...

  root_block_device {
    volume_size           = 20    # GB (default is 8GB)
    volume_type           = "gp3" # General Purpose SSD (better performance than gp2)
    delete_on_termination = true  # Clean up on instance termination
    encrypted             = false # Enable for compliance requirements
  }
}
```

**Cost Impact**: Minimal (~$2/month for 20GB gp3 vs ~$0.80/month for 8GB)

**Performance**: gp3 provides 3,000 IOPS baseline (vs gp2's variable IOPS based on size)

### 🎯 Module Internal References

**Challenge**: Resources within the unified module need to reference each other without creating circular dependencies.

**Solution**: Use direct resource references instead of variables for internal module resources.

**Example**:

```terraform
# ✅ Correct: Direct reference within module
resource "aws_instance" "jenkinsDemoGitea_ec2_instance_ip" {
  subnet_id              = aws_subnet.jenkinsDemoGitea_public_subnets[0].id
  vpc_security_group_ids = [
    aws_security_group.jenkinsDemoGitea_sg_web.id,
    aws_security_group.jenkinsDemoGitea_sg_jenkins.id
  ]
}

# ❌ Incorrect: Using variables for internal references
resource "aws_instance" "jenkinsDemoGitea_ec2_instance_ip" {
  subnet_id              = var.subnet_id      # Don't do this for internal resources
  vpc_security_group_ids = var.security_groups # Don't do this for internal resources
}
```

**Key Principle**: Variables (`var.*`) are only for inputs from the root module. Internal module resources reference each other directly using `aws_resource.name.attribute` syntax.

---

## 📦 Terraform Module Structure

### Why the "Unified Module" Pattern?

This project uses a **unified module architecture** where all infrastructure resources are organized under a single `modules/` directory and loaded as one cohesive unit. This design decision was made to address Terraform's module requirements and improve code organization.

### The Problem We Solved

**Initial Approach (Didn't Work):**

```terraform
# ❌ This fails - Terraform cannot use individual .tf files as modules
module "networking" {
  source = "./modules/networking.tf"  # Individual file
}
module "jenkins" {
  source = "./modules/jenkins.tf"     # Individual file
}
```

**Why it failed:** Terraform modules must be **directories**, not individual files. Each module source must point to a folder containing related resources.

### The Solution: Unified Module Pattern

**Current Approach (Works):**

```terraform
# ✅ Single module that loads all infrastructure
module "jenkins_infrastructure" {
  source = "./modules"  # Entire directory

  # Pass all required variables once
  vpc_cidr       = var.vpc_cidr
  ami_id         = var.ec2_ami_id
  instance_type  = "t3.small"
  # ... all other variables
}
```

### How It Works

```
PROJECT_ROOT/
├── main.tf                    # Root: Calls the unified module
├── variables.tf               # Root: Declares input variables
├── outputs.tf                 # Root: Exposes module outputs
├── provider.tf                # AWS provider + S3 backend config
└── modules/                   # ← THE UNIFIED MODULE
    ├── variables.tf           # Module inputs (receives from root)
    ├── outputs.tf             # Module outputs (exposes to root)
    ├── networking.tf          # VPC, subnets, IGW, route tables
    ├── alb-security-group.tf  # ALB security group
    ├── security-groups.tf     # EC2 security groups
    ├── jenkins.tf             # EC2 instance with Jenkins
    ├── load-balancer.tf       # Application Load Balancer
    └── load-balancer-target-group.tf  # Target group + attachment
```

### Variable Flow

1. **Root (`main.tf`)**: Receives variables from user (`terraform.tfvars`)
2. **Module call**: Passes variables to `modules/` directory
3. **Module (`modules/variables.tf`)**: Declares what inputs it expects
4. **Resource files**: Use variables internally (e.g., `networking.tf` uses `var.vpc_cidr`)
5. **Outputs (`modules/outputs.tf`)**: Exposes created resources (VPC ID, subnet IDs, etc.)
6. **Root (`outputs.tf`)**: Exposes module outputs to user

**Example:**

```terraform
# terraform.tfvars (user input)
vpc_cidr = "10.0.0.0/16"

# main.tf (root)
module "jenkins_infrastructure" {
  source   = "./modules"
  vpc_cidr = var.vpc_cidr  # ← Pass to module
}

# modules/variables.tf
variable "vpc_cidr" {
  type = string
}

# modules/networking.tf
resource "aws_vpc" "main" {
  cidr_block = var.vpc_cidr  # ← Use internally
}

# modules/outputs.tf
output "vpc_id" {
  value = aws_vpc.main.id
}

# outputs.tf (root)
output "vpc_id" {
  value = module.jenkins_infrastructure.vpc_id  # ← Expose to user
}
```

### Benefits of This Approach

✅ **Terraform Compatibility**: Modules are directories (as Terraform requires)  
✅ **Logical Organization**: Related resources grouped by function in separate files  
✅ **Single Entry Point**: One module call in `main.tf` instead of 6+ separate modules  
✅ **Internal References**: Resources can reference each other directly within the module (e.g., `aws_vpc.main.id`)  
✅ **Maintainability**: Add new resources by creating new `.tf` files in `modules/`  
✅ **No Duplication**: Variables and outputs declared once in `modules/variables.tf` and `modules/outputs.tf`

### Trade-offs

⚠️ **Tight Coupling**: All resources are in one module, so you can't selectively deploy only networking or only Jenkins  
⚠️ **Variable Passing**: Root must pass ALL required variables to the module in one call  
⚠️ **Learning Curve**: Developers must understand the boundary between root and module scopes

### When to Use This Pattern

✅ **Good for:**

- Complete application stacks deployed together (like this Jenkins setup)
- Projects where all resources are interdependent
- Small to medium infrastructure projects
- Academic/learning projects demonstrating Terraform concepts

❌ **Consider alternatives for:**

- Microservices architectures requiring independent deployments
- Multi-environment setups needing selective resource updates
- Large enterprise projects with multiple teams managing different components

---

### 📋 Architectural Decisions for Academic Context

This project implements certain architectural patterns that differ from production best practices. These decisions were made deliberately for educational purposes and cost optimization:

#### 🔹 Single Availability Zone Deployment

**Decision**: Infrastructure is deployed in a single availability zone (us-east-1a) instead of multiple AZs.

**Rationale**:

- **Cost Optimization**: Reduces data transfer costs between AZs (typically $0.01-0.02 per GB)
- **Simplicity**: Easier to understand and manage for learning purposes
- **Free Tier Alignment**: Minimizes resource consumption for academic budgets
- **Demo Suitability**: Single AZ is sufficient for development/testing environments

**Production Consideration**:

> ⚠️ **AWS Best Practice**: Production workloads should span at least 2 availability zones for high availability and fault tolerance. Application Load Balancers should distribute traffic across multiple AZs to ensure resilience against zone-level failures. For production deployments, configure `availability_zones = ["us-east-1a", "us-east-1b"]` and ensure EC2 instances are launched in both zones.

#### 🔹 Jenkins in Public Subnet

**Decision**: The Jenkins EC2 instance is deployed in a public subnet with a public IP address.

**Rationale**:

- **NAT Gateway Cost Avoidance**: NAT Gateways cost ~$0.045/hour (~$32/month), which is significant for academic projects
- **Direct SSH Access**: Simplifies debugging and administrative tasks during learning
- **Package Installation**: EC2 can directly download Jenkins updates and plugins from the internet without NAT
- **Educational Simplicity**: Reduces architectural complexity for students focusing on CI/CD concepts

**Security Measures**:

- Security groups restrict SSH access to specific IP ranges
- Jenkins port (8080) is only accessible through the Application Load Balancer
- Regular security group audits are recommended

**Production Consideration**:

> ⚠️ **AWS Best Practice**: Production Jenkins servers should be deployed in **private subnets** to minimize attack surface. Access should be routed through:
>
> - **Application Load Balancer** (in public subnet) for web traffic
> - **NAT Gateway** for outbound internet access (package updates, plugin downloads)
> - **Bastion Host** or **AWS Systems Manager Session Manager** for administrative SSH access
>
> Private subnet deployment follows the **defense-in-depth** security model, ensuring that even if perimeter security is compromised, application servers remain protected from direct internet exposure. This architecture is required for compliance frameworks like PCI-DSS, HIPAA, and SOC 2.

#### 🎯 Summary

This architecture prioritizes **learning objectives** and **cost efficiency** over production-grade high availability and security. It provides a functional Jenkins environment suitable for:

- Learning Terraform infrastructure as code
- Understanding AWS networking concepts
- Developing CI/CD pipelines
- Testing Jenkins plugins and configurations
- Academic projects and demonstrations

For production deployments, implement multi-AZ architecture with private subnets, NAT Gateways, and bastion hosts as outlined in the considerations above

---

## 🚀 Deployment Overview

This repository uses a **two-phase deployment** approach:

### Phase 1: Backend Setup (S3 + DynamoDB)

**Purpose**: Creates the infrastructure to store Terraform state remotely  
**Action**: Run `./setup-backend.sh`  
**What it does**:

- Creates S3 bucket for state storage (versioned, encrypted)
- Creates DynamoDB table for state locking
- Automatically configures `provider.tf` with backend settings

### Phase 2: Infrastructure Deployment

**Purpose**: Deploys Jenkins infrastructure (VPC, EC2, ALB, Security Groups)  
**Action**: Run `terraform init`, `terraform plan`, `terraform apply`  
**State storage**: Terraform state is automatically stored in the S3 bucket created in Phase 1

**Why this approach?**  
Terraform needs an S3 bucket to store its state **before** it can deploy infrastructure. This creates a "chicken-and-egg" problem. The bootstrap phase solves this by creating the backend infrastructure first using local state, then the main infrastructure uses the remote S3 backend.

📖 **Detailed documentation**: See [REMOTE-STATE-SETUP.md](./REMOTE-STATE-SETUP.md) for complete backend setup guide.

---

## ⚡ Quick Start

### Prerequisites

1. **AWS Account** with appropriate permissions
2. **AWS CLI** configured with credentials (`aws configure`)
3. **Terraform** installed (v1.0+)
4. **SSH key pair** generated at `~/.ssh/id_rsa.pub` (standard location)
   - ⚠️ **Note**: Terraform automatically reads from this location using `pathexpand()`
   - Works on Windows (`C:/Users/YourUser/.ssh/id_rsa.pub`), Linux, and macOS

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

⚠️ **Important**: The key should be at the standard location `~/.ssh/id_rsa.pub` for automatic detection.

```bash
# Generate a new SSH key pair at the default location
ssh-keygen -t rsa -b 4096 -f ~/.ssh/id_rsa -N ""

# Verify the public key was created
cat ~/.ssh/id_rsa.pub
```

**Windows PowerShell**:

```powershell
# Generate key
ssh-keygen -t rsa -b 4096 -f $env:USERPROFILE\.ssh\id_rsa

# View public key
Get-Content $env:USERPROFILE\.ssh\id_rsa.pub
```

**Note**: The Terraform configuration automatically reads this file. You don't need to copy/paste it into `terraform.tfvars`.

### Step 4: Configure Admin IPs for SSH Access 🔐

**IMPORTANT**: This project uses **AWS SSM Parameter Store** to securely manage which IP addresses can SSH into the Jenkins server. You have two configuration options:

#### **Option A: AWS SSM Parameter Store** (Recommended for teams)

This stores your admin IPs securely in AWS and keeps them out of your git repository.

**4.1. Create the SSM Parameter in AWS**

```bash
# First, find your current public IP address:
# Linux/Mac:
curl https://api.ipify.org

# Windows PowerShell:
Invoke-WebRequest -Uri https://api.ipify.org | Select-Object -ExpandProperty Content

# Then create the SSM parameter with your IP (replace YOUR_IP with the actual IP):
aws ssm put-parameter \
    --name "/jenkins/admin_ips" \
    --value "YOUR_IP/32" \
    --type "StringList" \
    --description "IP addresses allowed for SSH access to Jenkins" \
    --region us-east-1 \
    --profile terraform-user
```

**Example:**

```bash
# If your IP is 203.0.113.45:
aws ssm put-parameter \
    --name "/jenkins/admin_ips" \
    --value "203.0.113.45/32" \
    --type "StringList" \
    --description "IP addresses allowed for SSH access to Jenkins" \
    --region us-east-1 \
    --profile terraform-user
```

**4.2. Add Team Member IPs** (Optional)

```bash
# To add multiple IPs (comma-separated, no spaces):
aws ssm put-parameter \
    --name "/jenkins/admin_ips" \
    --value "203.0.113.45/32,198.51.100.78/32" \
    --type "StringList" \
    --description "IP addresses allowed for SSH access to Jenkins" \
    --region us-east-1 \
    --profile terraform-user \
    --overwrite
```

**4.3. Verify the Parameter**

```bash
aws ssm get-parameter --name "/jenkins/admin_ips" --profile terraform-user
```

**4.4. Required IAM Permissions**

Your `terraform-user` needs these permissions to read the parameter:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": ["ssm:GetParameter", "ssm:GetParameters"],
      "Resource": "arn:aws:ssm:us-east-1:*:parameter/jenkins/*"
    }
  ]
}
```

To add this policy:

1. Go to AWS Console → IAM → Users → terraform-user
2. Click "Add permissions" → "Create inline policy"
3. Switch to JSON tab and paste the above policy
4. Name it: `TerraformSSMPolicy` (or any name you prefer)

---

#### **Option B: Local Configuration File** (For development/testing)

If you prefer not to use SSM or are testing locally:

**4.1. Copy the example configuration:**

```bash
cp terraform.tfvars.local.example terraform.tfvars.local
```

**4.2. Edit `terraform.tfvars.local`:**

```hcl
# Disable SSM and use local configuration
use_ssm_for_admin_ips = false

# Add your IP address (find it with: curl https://api.ipify.org)
admin_ips_fallback = [
  "203.0.113.45/32",   # Your IP
  "198.51.100.78/32"   # Team member IP
]
```

**Note**: `terraform.tfvars.local` is in `.gitignore` and will NOT be committed to version control.

---

### Step 5: Setup Backend (S3 + DynamoDB) 🏗️

**Run the automated backend setup script:**

```bash
./setup-backend.sh
```

This will:

1. Create S3 bucket for Terraform state storage
2. Create DynamoDB table for state locking
3. Update `provider.tf` with backend configuration
4. Display next steps

**Expected output:**

```
✅ Bootstrap complete!

Backend resources created:
  S3 Bucket: terraform-state-jenkins
  DynamoDB Table: terraform-state-locks
  provider.tf: Updated with backend configuration

Next step: Run manually
  terraform init
```

📖 **Alternative methods**: See [REMOTE-STATE-SETUP.md](./REMOTE-STATE-SETUP.md) for manual setup or troubleshooting.

---

### Step 6: Configure Terraform variables (Optional)

The default configuration works out of the box. Optionally customize `terraform.tfvars`:

```hcl
# Optional: Update if using different region or AMI
ec2_ami_id = "ami-0157af9aea2eef346"  # Amazon Linux 2023 in us-east-1

# Optional: Customize VPC and subnet CIDRs if needed
vpc_cidr = "10.0.0.0/16"
cidr_public_subnet = ["10.0.1.0/24"]
```

### Step 7: Initialize and deploy

```bash
# Initialize Terraform (downloads providers, configures S3 backend)
terraform init

# Preview the infrastructure changes
terraform plan

# Deploy the infrastructure
terraform apply
```

**Note**: After `setup-backend.sh` completes, your Terraform state will be stored in S3 (`s3://terraform-state-jenkins/jenkins/terraform.tfstate`), not locally.

### Step 8: Access Jenkins

After successful deployment, Terraform outputs the connection details:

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

### Step 8: Get Jenkins initial password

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

### Technical Impact on main.tf Structure

This architectural decision fundamentally changed how the root `main.tf` orchestrates infrastructure deployment:

**Previous Approach (Multiple Module Calls):**

```terraform
# ❌ Old: Each directory was a separate module
module "networking" {
  source             = "./networking"
  vpc_cidr           = var.vpc_cidr
  availability_zones = var.availability_zones
}

module "security_groups" {
  source  = "./security-groups"
  vpc_id  = module.networking.vpc_id  # Cross-module dependency
  admin_ips = var.admin_ips
}

module "jenkins" {
  source             = "./jenkins"
  subnet_id          = module.networking.subnet_ids[0]  # Cross-module dependency
  security_group_ids = module.security_groups.sg_ids    # Cross-module dependency
  ami_id             = var.ec2_ami_id
}

module "load_balancer" {
  source      = "./load-balancer"
  vpc_id      = module.networking.vpc_id      # Cross-module dependency
  subnet_ids  = module.networking.subnet_ids  # Cross-module dependency
  target_id   = module.jenkins.instance_id    # Cross-module dependency
}
```

**Issues with this approach:**

- ⚠️ **Complex Dependency Chain**: Each module depends on outputs from previous modules
- ⚠️ **Verbose Configuration**: Variables must be passed multiple times across module boundaries
- ⚠️ **Implicit Ordering**: Terraform must determine correct execution order based on dependencies
- ⚠️ **Difficult Refactoring**: Moving resources between modules requires updating multiple dependency chains
- ⚠️ **State Management**: Each module maintains separate state sections, complicating troubleshooting

**Current Approach (Unified Module):**

```terraform
# ✅ New: Single module encapsulates entire infrastructure
module "jenkins_infrastructure" {
  source = "./modules"  # Single directory with all .tf files

  # Input variables (passed once)
  vpc_cidr            = var.vpc_cidr
  vpc_name            = var.vpc_name
  cidr_public_subnet  = var.cidr_public_subnet
  availability_zones  = var.availability_zones
  admin_ips           = local.admin_ips
  ami_id              = var.ec2_ami_id
  instance_type       = "t3.small"
  lb_name             = "jenkinsDemoGitea-alb"
  # ... all other variables
}
```

**Advantages of unified module:**

- ✅ **Single Module Call**: `main.tf` becomes dramatically simpler (50+ lines → 30 lines)
- ✅ **Internal Dependencies**: Resources reference each other directly within the module (`aws_vpc.main.id`)
- ✅ **No Cross-Module Variables**: Eliminates the need for `module.networking.vpc_id` patterns
- ✅ **Atomic Deployment**: Entire infrastructure treated as one cohesive unit
- ✅ **Simplified State**: Single module state section instead of multiple
- ✅ **Easier Testing**: Can validate entire stack with one `terraform plan`

**Key Principle:**

> When modules are tightly coupled and always deployed together (like VPC → Security Groups → EC2 → Load Balancer), treating them as a **unified module** eliminates artificial boundaries and simplifies architecture. The physical file separation (`networking.tf`, `jenkins.tf`, etc.) remains for code organization, but Terraform sees them as one logical unit.

**Trade-off:**

This pattern sacrifices **modularity** (can't deploy networking independently) in favor of **simplicity** (no complex inter-module dependencies). For this Jenkins CI/CD infrastructure where all components are interdependent, this trade-off is appropriate.
