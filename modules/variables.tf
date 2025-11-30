# Input variables for the jenkins_infrastructure module
# These are passed from the root main.tf

# VPC and Networking
variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
}

variable "vpc_name" {
  description = "Name of the VPC"
  type        = string
}

variable "cidr_public_subnet" {
  description = "CIDR blocks for public subnets"
  type        = list(string)
}

variable "cidr_private_subnet" {
  description = "CIDR blocks for private subnets"
  type        = list(string)
}

variable "availability_zones" {
  description = "List of availability zones"
  type        = list(string)
}

# Security Groups
variable "alb_sg_name" {
  description = "Name for ALB security group"
  type        = string
}

variable "ec2_sg_name" {
  description = "Name for EC2 security group"
  type        = string
}

variable "ec2_jenkins_sg_name" {
  description = "Name for Jenkins security group"
  type        = string
}

variable "admin_ips" {
  description = "List of admin IP addresses allowed for SSH"
  type        = list(string)
}

# EC2 Instance
variable "ami_id" {
  description = "AMI ID for EC2 instance"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
}

variable "tag_name" {
  description = "Tag name for EC2 instance"
  type        = string
}

variable "public_key" {
  description = "SSH public key"
  type        = string
}

variable "enable_public_ip_address" {
  description = "Enable public IP for EC2"
  type        = bool
}

variable "user_data_install_jenkins" {
  description = "User data script for Jenkins installation"
  type        = string
}

# Load Balancer
variable "lb_name" {
  description = "Name of the load balancer"
  type        = string
}

variable "is_external" {
  description = "Is load balancer external"
  type        = bool
}

variable "lb_type" {
  description = "Type of load balancer"
  type        = string
}

variable "lb_listner_port" {
  description = "Load balancer listener port"
  type        = number
}

variable "lb_listner_protocol" {
  description = "Load balancer listener protocol"
  type        = string
}

variable "lb_listner_default_action" {
  description = "Default action for listener"
  type        = string
}

variable "lb_target_group_attachment_port" {
  description = "Port for target group attachment"
  type        = number
}

# Target Group
variable "lb_target_group_name" {
  description = "Name of target group"
  type        = string
}

variable "lb_target_group_port" {
  description = "Port for target group"
  type        = number
}

variable "lb_target_group_protocol" {
  description = "Protocol for target group"
  type        = string
}

# Common
variable "common_tags" {
  description = "Common tags to apply to all resources"
  type        = map(string)
  default     = {}
}
