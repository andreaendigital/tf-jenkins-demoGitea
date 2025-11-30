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
    end

    subgraph AWS["☁️ AWS Region: us-east-1"]
        subgraph VPC["VPC: jenkinsDemoGitea (10.0.0.0/16)"]
            IGW[🌐 Internet Gateway]

            subgraph AZ1["📍 Availability Zone: us-east-1a"]
                PubSub1["Public Subnet<br/>10.0.1.0/24"]
                PrivSub1["Private Subnet<br/>10.0.3.0/24"]
            end

            ALB["⚖️ Application Load Balancer<br/>(Port 80)"]

            subgraph SecurityGroups["🔒 Security Groups"]
                SGWeb["SG: Web<br/>(SSH 22, HTTP 80, HTTPS 443)"]
                SGJenkins["SG: Jenkins<br/>(Port 8080)"]
            end

            EC2["🖥️ EC2 Instance<br/>Jenkins Server<br/>Amazon Linux 2023<br/>t3.small"]
        end
    end

    User -->|"HTTP (Port 80)"| ALB
    IGW -->|Routes traffic| ALB
    ALB -->|"Forwards to Port 8080"| EC2
    User -.->|"SSH (Port 22)"| EC2

    PubSub1 ---|Contains| ALB
    PubSub1 ---|Contains| EC2

    SGWeb -->|Applied to| EC2
    SGJenkins -->|Applied to| EC2

    style User fill:#e1f5ff,stroke:#01579b,stroke-width:2px
    style ALB fill:#ff9800,stroke:#e65100,stroke-width:2px
    style EC2 fill:#4caf50,stroke:#1b5e20,stroke-width:2px
    style VPC fill:#f5f5f5,stroke:#424242,stroke-width:2px
    style SGWeb fill:#ffeb3b,stroke:#f57f17,stroke-width:2px
    style SGJenkins fill:#ffeb3b,stroke:#f57f17,stroke-width:2px
    style IGW fill:#03a9f4,stroke:#01579b,stroke-width:2px
    style SecurityGroups fill:#fff9c4,stroke:#f57f17,stroke-width:2px,stroke-dasharray: 5 5
```

### Key Components

- **VPC (10.0.0.0/16)**: Isolated network with public and private subnets in a single availability zone
- **Application Load Balancer**: Distributes HTTP traffic (port 80) to Jenkins on port 8080
- **EC2 Instance**: t3.small instance running Amazon Linux 2023 with Jenkins pre-installed
- **Security Groups**:
  - Web SG: Allows SSH (22), HTTP (80), and HTTPS (443)
  - Jenkins SG: Allows Jenkins UI access (8080)
- **Internet Gateway**: Enables public internet access for the VPC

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
