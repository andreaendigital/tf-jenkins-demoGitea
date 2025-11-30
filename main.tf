# Networking module: creates VPC, public and private subnets in us-east-1
module "networking" {
  source               = "./modules/networking.tf"
  vpc_cidr             = var.vpc_cidr
  vpc_name             = var.vpc_name
  cidr_public_subnet   = var.cidr_public_subnet
  availability_zones   = var.availability_zones
  cidr_private_subnet  = var.cidr_private_subnet
  common_tags          = var.common_tags
}

# ALB Security Group: HTTP/HTTPS from internet
module "alb_security_group" {
  source      = "./modules/alb-security-group.tf"
  alb_sg_name = "SG for ALB - Allow HTTP(80) and HTTPS(443) from internet"
  vpc_id      = module.networking.jenkinsDemoGitea_vpc_id
  common_tags = var.common_tags
}

# EC2 Security Groups: SSH from admin IPs, Jenkins 8080 from ALB only
module "security_group" {
  source                = "./modules/security-groups.tf"
  ec2_sg_name           = "SG for EC2 - SSH from admin IPs only"
  vpc_id                = module.networking.jenkinsDemoGitea_vpc_id
  ec2_jenkins_sg_name   = "SG for Jenkins - Port 8080 from ALB only"
  admin_ips             = local.admin_ips
  alb_security_group_id = module.alb_security_group.sg_jenkinsDemoGitea_alb_id
  common_tags           = var.common_tags
}

# Jenkins EC2 instance module: deploys Jenkins on Amazon Linux with user_data script
module "jenkins" {
  source                    = "./modules/jenkins.tf"
  ami_id                    = var.ec2_ami_id
  instance_type             = "t3.small" # Free Tier compatible
  tag_name                  = "Jenkins:Amazon Linux EC2"
  public_key                = var.public_key
  subnet_id                 = tolist(module.networking.jenkinsDemoGitea_public_subnets)[0]
sg_for_jenkins = [
  module.security_group.sg_jenkinsDemoGitea_web_id,
  module.security_group.sg_jenkinsDemoGitea_jenkins_id
]
  enable_public_ip_address  = true
  user_data_install_jenkins = templatefile("./jenkins-runner-script/jenkins-installer.sh", {})
  common_tags               = var.common_tags
}

# Target group for Jenkins EC2 instance
module "lb_target_group" {
  source                   = "./modules/load-balancer-target-group.tf"
  lb_target_group_name     = "jenkinsDemoGitea-lb-target-group"
  lb_target_group_port     = 8080
  lb_target_group_protocol = "HTTP"
  vpc_id                   = module.networking.jenkinsDemoGitea_vpc_id
  ec2_instance_id          = module.jenkins.jenkins_ec2_instance_ip
  common_tags              = var.common_tags
}

# Application Load Balancer module
module "alb" {
  source                          = "./modules/load-balancer.tf"
  lb_name                         = "jenkinsDemoGitea-alb"
  is_external                     = false
  lb_type                         = "application"
  sg_enable_ssh_https             = module.alb_security_group.sg_jenkinsDemoGitea_alb_id
  subnet_ids                      = tolist(module.networking.jenkinsDemoGitea_public_subnets)
  tag_name                        = "jenkinsDemoGitea-alb"
  lb_target_group_arn             = module.lb_target_group.jenkinsDemoGitea_lb_target_group_arn
  ec2_instance_id                 = module.jenkins.jenkins_ec2_instance_ip
  lb_listner_port                 = 80
  lb_listner_protocol             = "HTTP"
  lb_listner_default_action       = "forward"
  lb_target_group_attachment_port = 8080
  common_tags                     = var.common_tags
  #lb_https_listner_port     = 443
  #lb_https_listner_protocol = "HTTPS"
  #jenkinsDemoGitea_acm_arn  = module.aws_ceritification_manager.jenkinsDemoGitea_acm_arn
}

/* #In case to use domain name:
# Route53 hosted zone module
module "hosted_zone" {
  source          = "./hosted-zone"
  domain_name     = " "
  aws_lb_dns_name = module.alb.aws_lb_dns_name
  aws_lb_zone_id  = module.alb.aws_lb_zone_id
}

module "aws_ceritification_manager" {
  source         = "./certificate-manager"
  domain_name    = " "
  hosted_zone_id = module.hosted_zone.hosted_zone_id
}
*/

# HTTPS listener variables are commented out because jenkinsDemoGitea does not use Route 53 or SSL certificates.
# To enable HTTPS in the future, uncomment these lines and define the corresponding variables in the module.