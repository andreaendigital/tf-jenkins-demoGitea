# Input variables


# Resource: Load Balancer Target Group
resource "aws_lb_target_group" "jenkinsDemoGitea_lb_target_group" {
  name     = var.lb_target_group_name
  port     = var.lb_target_group_port
  protocol = var.lb_target_group_protocol
  vpc_id   = aws_vpc.jenkinsDemoGitea_vpc_us_east_1.id

    health_check {
    path                = "/login"
    port                = 8080
    healthy_threshold   = 6
    unhealthy_threshold = 2
    timeout             = 2
    interval            = 5
    matcher             = "200" # has to be HTTP 200 or fails
  }

  tags = merge(var.common_tags, {
    Name    = var.lb_target_group_name
    Purpose = "Jenkins CI/CD"
  })


}

# Resource: Attach EC2 to Target Group
resource "aws_lb_target_group_attachment" "jenkinsDemoGitea_lb_target_group_attachment" {
  target_group_arn = aws_lb_target_group.jenkinsDemoGitea_lb_target_group.arn
  target_id        = aws_instance.jenkinsDemoGitea_ec2_instance_ip.id
  port             = 8080
}

# This module creates a Target Group and attaches an EC2 instance to it.
# Health check is configured on port 8080 and path /login.
# Ensure the EC2 instance and listener are configured to respond on this path and port.