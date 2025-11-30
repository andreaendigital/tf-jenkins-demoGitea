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

1. Clone the repository:

   git clone https://github.com/andreaendigital/tf-jenkins-demoGitea
   cd jenkins-infra

```bash
cd infra
terraform init
terraform plan
terraform apply
```

- Update terraform.tfvars with your settings (see below)

## Configuration

Update `terraform.tfvars` with your settings:

- `public_key`: Your SSH public key
- `ec2_ami_id`: AMI ID for Amazon Linux 2023

## Access the Application

After deployment get the public IP::

```bash
# Get connection details
terraform output alb_dns_name
terraform output ec2_public_ip

# Access via Load Balancer
http://<alb-dns-name>

# Direct EC2 access
http://<ec2-public-ip>:8080
```

Connect via SSH:
ssh -i ~/.ssh/your_key ec2-user@<jenkins_public_ip>

- Retrieve the initial admin password:
  sudo cat /var/lib/jenkins/secrets/initialAdminPassword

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
