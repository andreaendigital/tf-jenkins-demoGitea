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

  root_block_device {
    volume_size           = 20
    volume_type           = "gp3"
    delete_on_termination = true
    encrypted             = false
  }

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
  # Changed key name to force AWS to register it fresh
  key_name   = "jenkins-key-gitea"
  
  # Read the SSH public key from user's home directory (works on any OS)
  public_key = file(pathexpand("~/.ssh/id_rsa.pub"))
}