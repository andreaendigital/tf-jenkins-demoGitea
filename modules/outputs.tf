# Outputs from the jenkins_infrastructure module

# Networking outputs
output "jenkinsDemoGitea_vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.jenkinsDemoGitea_vpc_us_east_1.id
}

output "jenkinsDemoGitea_public_subnets" {
  description = "Public subnet IDs"
  value       = aws_subnet.jenkinsDemoGitea_public_subnets.*.id
}

output "public_subnet_cidr_block" {
  description = "Public subnet CIDR blocks"
  value       = aws_subnet.jenkinsDemoGitea_public_subnets.*.cidr_block
}

# Security Group outputs
output "sg_jenkinsDemoGitea_alb_id" {
  description = "ALB Security Group ID"
  value       = aws_security_group.jenkinsDemoGitea_sg_alb.id
}

output "sg_jenkinsDemoGitea_web_id" {
  description = "EC2 Web Security Group ID"
  value       = aws_security_group.jenkinsDemoGitea_sg_web.id
}

output "sg_jenkinsDemoGitea_jenkins_id" {
  description = "Jenkins Security Group ID"
  value       = aws_security_group.jenkinsDemoGitea_sg_jenkins.id
}

# EC2 outputs
output "jenkins_ec2_instance_ip" {
  description = "Jenkins EC2 instance ID"
  value       = aws_instance.jenkinsDemoGitea_ec2_instance_ip.id
}

output "jenkins_ec2_instance_public_ip" {
  description = "Jenkins EC2 public IP"
  value       = aws_instance.jenkinsDemoGitea_ec2_instance_ip.public_ip
}

# Load Balancer outputs
output "jenkinsDemoGitea_lb_target_group_arn" {
  description = "Target Group ARN"
  value       = aws_lb_target_group.jenkinsDemoGitea_lb_target_group.arn
}

output "alb_dns_name" {
  description = "ALB DNS name"
  value       = aws_lb.jenkinsDemoGitea_alb.dns_name
}

output "alb_zone_id" {
  description = "ALB Zone ID"
  value       = aws_lb.jenkinsDemoGitea_alb.zone_id
}
