# Input variables for Jenkins EC2 instance





# Resource: EC2 instance for Jenkins
resource "aws_instance" "jenkinsDemoGitea_ec2_instance_ip" {
  ami                         = var.ami_id
  instance_type               = var.instance_type
  key_name                    = aws_key_pair.jenkinsDemoGitea_ec2_instance_public_key.key_name
  subnet_id                   = aws_subnet.jenkinsDemoGitea_public_subnets[0].id
  vpc_security_group_ids      = [aws_security_group.jenkinsDemoGitea_sg_web.id, aws_security_group.jenkinsDemoGitea_sg_jenkins.id]
  associate_public_ip_address = var.enable_public_ip_address
  user_data                   = var.user_data_install_jenkins

  tags = merge(var.common_tags, {
    Name    = var.tag_name
    Purpose = "Jenkins CI/CD"
  })


  metadata_options {
    http_endpoint = "enabled"  # Enable the IMDSv2 endpoint
    http_tokens   = "required" # Require the use of IMDSv2 tokens
  }
}

resource "aws_key_pair" "jenkinsDemoGitea_ec2_instance_public_key" {
  key_name   = "aws_ec2_terraform"
  public_key = var.public_key

  lifecycle {
    ignore_changes = [public_key]
  }
}