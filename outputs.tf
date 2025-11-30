# Outputs for jenkinsDemoGitea infrastructure
# These values help verify the deployment and connect to key resources like EC2 and ALB
# Useful for debugging, monitoring, and CI/CD integration


# Output: Public IP of Jenkins EC2 instance
output "jenkins_ec2_public_ip" {
  description = "Public IP address of the Jenkins EC2 instance"
  value       = module.jenkins_infrastructure.jenkins_ec2_instance_public_ip
}

# Output: Load Balancer DNS name
output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer"
  value       = module.jenkins_infrastructure.alb_dns_name
}

# Output: Load Balancer Zone ID
output "alb_zone_id" {
  description = "Zone ID of the Application Load Balancer"
  value       = module.jenkins_infrastructure.alb_zone_id
}

# Output: Target Group ARN
output "alb_target_group_arn" {
  description = "ARN of the Load Balancer Target Group"
  value       = module.jenkins_infrastructure.jenkinsDemoGitea_lb_target_group_arn
}

# Output: Security Group IDs
output "sg_web_id" {
  description = "Security Group ID for SSH, HTTP, HTTPS"
  value       = module.jenkins_infrastructure.sg_jenkinsDemoGitea_web_id
}

output "sg_jenkins_id" {
  description = "Security Group ID for Jenkins port 8080"
  value       = module.jenkins_infrastructure.sg_jenkinsDemoGitea_jenkins_id
}