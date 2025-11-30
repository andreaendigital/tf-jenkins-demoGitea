# Main Terraform configuration
# Single module call that loads all infrastructure from ./modules directory

# Data source: Read admin IPs from AWS SSM Parameter Store
data "aws_ssm_parameter" "admin_ips" {
  count = var.use_ssm_for_admin_ips ? 1 : 0
  name  = "/jenkins/admin_ips"
}

# Local values: Process admin IPs from SSM or use fallback
locals {
  admin_ips = var.use_ssm_for_admin_ips ? split(",", data.aws_ssm_parameter.admin_ips[0].value) : var.admin_ips_fallback
}

# Single module that contains all infrastructure resources
module "jenkins_infrastructure" {
  source = "./modules"

  # VPC and Networking
  vpc_cidr            = var.vpc_cidr
  vpc_name            = var.vpc_name
  cidr_public_subnet  = var.cidr_public_subnet
  cidr_private_subnet = var.cidr_private_subnet
  availability_zones  = var.availability_zones

  # Security Groups
  alb_sg_name         = "SG for ALB - Allow HTTP(80) and HTTPS(443) from internet"
  ec2_sg_name         = "SG for EC2 - SSH from admin IPs only"
  ec2_jenkins_sg_name = "SG for Jenkins - Port 8080 from ALB only"
  admin_ips           = local.admin_ips

  # EC2 Instance
  ami_id                    = var.ec2_ami_id
  instance_type             = "t3.small"
  tag_name                  = "Jenkins:Amazon Linux EC2"
  public_key                = var.public_key
  enable_public_ip_address  = true
  user_data_install_jenkins = templatefile("./jenkins-runner-script/jenkins-installer.sh", {})

  # Load Balancer
  lb_name                         = "jenkinsDemoGitea-alb"
  is_external                     = false
  lb_type                         = "application"
  lb_listner_port                 = 80
  lb_listner_protocol             = "HTTP"
  lb_listner_default_action       = "forward"
  lb_target_group_attachment_port = 8080

  # Target Group
  lb_target_group_name     = "jenkinsDemoGitea-lb-target-group"
  lb_target_group_port     = 8080
  lb_target_group_protocol = "HTTP"

  # Common tags
  common_tags = var.common_tags
}