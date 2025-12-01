# Input variables



# Security Group: Allow SSH from admin IPs only
resource "aws_security_group" "jenkinsDemoGitea_sg_web" {
  name        = var.ec2_sg_name
  description = "Allow SSH from authorized admin IPs only"
  vpc_id      = aws_vpc.jenkinsDemoGitea_vpc_us_east_1.id

  # IPv4 SSH access
  dynamic "ingress" {
    for_each = [for ip in var.admin_ips : ip if can(regex("^([0-9]{1,3}\\.){3}[0-9]{1,3}/[0-9]{1,2}$", ip))]
    content {
      description = "Allow SSH from authorized admin IPs (IPv4)"
      from_port   = 22
      to_port     = 22
      protocol    = "tcp"
      cidr_blocks = [ingress.value]
    }
  }

  # IPv6 SSH access
  dynamic "ingress" {
    for_each = [for ip in var.admin_ips : replace(ip, "/32", "/128") if can(regex(":", ip))]
    content {
      description      = "Allow SSH from authorized admin IPs (IPv6)"
      from_port        = 22
      to_port          = 22
      protocol         = "tcp"
      ipv6_cidr_blocks = [ingress.value]
    }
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