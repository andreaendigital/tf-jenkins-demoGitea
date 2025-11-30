# Input variables
variable "alb_sg_name" {}
variable "vpc_id" {}
variable "common_tags" {}

# Output: ALB Security Group ID
output "sg_jenkinsDemoGitea_alb_id" {
  value = aws_security_group.jenkinsDemoGitea_sg_alb.id
}

# Security Group: ALB - Allow HTTP and HTTPS from internet
resource "aws_security_group" "jenkinsDemoGitea_sg_alb" {
  name        = var.alb_sg_name
  description = "Security group for Application Load Balancer - allows HTTP/HTTPS from internet"
  vpc_id      = var.vpc_id

  ingress {
    description = "Allow HTTP from internet"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Allow HTTPS from internet"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Allow all outbound traffic to Jenkins EC2"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.common_tags, {
    Name    = var.alb_sg_name
    Purpose = "ALB internet-facing traffic (HTTP/HTTPS)"
  })
}
