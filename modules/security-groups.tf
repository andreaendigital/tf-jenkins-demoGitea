# Input variables



# Security Group: Allow SSH from admin IPs only
resource "aws_security_group" "jenkinsDemoGitea_sg_web" {
  name        = var.ec2_sg_name
  description = "Allow SSH from authorized admin IPs only"
  vpc_id      = aws_vpc.jenkinsDemoGitea_vpc_us_east_1.id

  ingress {
    description = "Allow SSH from authorized admin IPs (configured via SSM Parameter Store)"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = var.admin_ips
  }

  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.common_tags, {
    Name    = var.ec2_sg_name
    Purpose = "SSH access for administrators"
  })
}

# Security Group: Allow Jenkins (8080) only from ALB
resource "aws_security_group" "jenkinsDemoGitea_sg_jenkins" {
  name        = var.ec2_jenkins_sg_name
  description = "Allow access to Jenkins on port 8080 only from Application Load Balancer"
  vpc_id      = aws_vpc.jenkinsDemoGitea_vpc_us_east_1.id

  ingress {
    description     = "Allow Jenkins UI access only from ALB"
    from_port       = 8080
    to_port         = 8080
    protocol        = "tcp"
    security_groups = [aws_security_group.jenkinsDemoGitea_sg_alb.id]
  }

  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.common_tags, {
    Name    = var.ec2_jenkins_sg_name
    Purpose = "Jenkins UI access via ALB only"
  })
}