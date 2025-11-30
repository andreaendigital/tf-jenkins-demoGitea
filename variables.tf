# Input variables for jenkinsDemoGitea infrastructure
# These variables are used across modules (networking, EC2, security groups)
# Customize via terraform.tfvars or CLI flags

# S3 bucket name for storing remote Terraform state
variable "bucket_name" {
  type        = string
  description = "Name of the S3 bucket used for remote Terraform state storage"
}

# VPC configuration
variable "vpc_cidr" {
  type        = string
  description = "CIDR block for the jenkinsDemoGitea VPC (e.g., 10.0.0.0/16)"
}

variable "vpc_name" {
  type        = string
  description = "Name tag for the jenkinsDemoGitea VPC"
}

# Subnet configuration
variable "cidr_public_subnet" {
  type        = list(string)
  description = "List of CIDR blocks for public subnets"
}

variable "cidr_private_subnet" {
  type        = list(string)
  description = "List of CIDR blocks for private subnets"
}

# Availability Zones in us-east-1 (Free Tier region)
variable "availability_zones" {
  type        = list(string)
  description = "List of availability zones for subnet distribution (e.g., us-east-1a, us-east-1b)"
}

# EC2 SSH key
variable "public_key" {
  type        = string
  description = "SSH public key used to access the EC2 instance"
}

# Amazon Linux 2023 AMI ID (Free Tier eligible)
variable "ec2_ami_id" {
  type        = string
  description = "AMI ID for Amazon Linux 2023"
}

# Common tags applied to all AWS resources
variable "common_tags" {
  type        = map(string)
  description = "Common tags to be applied to all resources for consistency and cost tracking"
  default = {
    Project     = "jenkinsDemoGitea"
    CreatedBy   = "Terraform"
    Environment = "demo"
    CostCenter  = "FreeTier"
  }
}

# Security: Admin IPs for SSH access
variable "use_ssm_for_admin_ips" {
  type        = bool
  description = "Whether to use AWS SSM Parameter Store for admin IPs (true) or fallback variable (false)"
  default     = true
}

variable "admin_ips_fallback" {
  type        = list(string)
  description = "Fallback list of IP addresses allowed for SSH access (CIDR notation). Only used if use_ssm_for_admin_ips is false or SSM parameter doesn't exist."
  default     = []
  
  validation {
    condition     = length(var.admin_ips_fallback) == 0 || alltrue([for ip in var.admin_ips_fallback : can(regex("^([0-9]{1,3}\\.){3}[0-9]{1,3}/[0-9]{1,2}$", ip))])
    error_message = "Each IP must be in CIDR notation (e.g., 192.168.1.1/32)"
  }
}

# Data source: Read admin IPs from SSM Parameter Store
data "aws_ssm_parameter" "admin_ips" {
  count = var.use_ssm_for_admin_ips ? 1 : 0
  name  = "/jenkins/admin_ips"
  
  # If parameter doesn't exist, terraform will fail with clear error
}

# Local: Process admin IPs from SSM or fallback
locals {
  # SSM returns StringList as comma-separated values
  admin_ips = var.use_ssm_for_admin_ips && length(data.aws_ssm_parameter.admin_ips) > 0 ? split(",", data.aws_ssm_parameter.admin_ips[0].value) : var.admin_ips_fallback
  
  # Validation: Ensure at least one IP is configured
  validate_admin_ips = length(local.admin_ips) > 0 ? true : tobool("ERROR: No admin IPs configured. Either create SSM parameter '/jenkins/admin_ips' or set admin_ips_fallback variable.")
}