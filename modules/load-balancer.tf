# Input Variables
#variable "lb_https_listner_port" {}
#variable "lb_https_listner_protocol" {}
#variable "jenkinsDemoGitea_acm_arn" {}

#Output: DNS name of the load Balancer

#Output:Zone ID of the Load Balancer

#Resource: Application Load Balancer
resource "aws_lb" "jenkinsDemoGitea_alb" {
  name               = var.lb_name
  internal           = var.is_external
  load_balancer_type = var.lb_type
  security_groups    = [aws_security_group.jenkinsDemoGitea_sg_alb.id]
  subnets            = aws_subnet.jenkinsDemoGitea_public_subnets[*].id

  enable_deletion_protection = false

  tags = merge(var.common_tags, {
    Name    = var.tag_name
    Purpose = "Jenkins CI/CD"
  })

}

# Resource: HTTP listener
resource "aws_lb_listener" "jenkinsDemoGitea_lb_listener" {
  load_balancer_arn = aws_lb.jenkinsDemoGitea_alb.arn
  port              = var.lb_listner_port
  protocol          = var.lb_listner_protocol

  default_action {
    type             = var.lb_listner_default_action
    target_group_arn = aws_lb_target_group.jenkinsDemoGitea_lb_target_group.arn
  }
}

/*
# Uncomment this block if you add ACM certificate for HTTPS

# https listner on port 443
resource "aws_lb_listener" "demoCar_1_lb_https_listner" {
  load_balancer_arn = aws_lb.demoCar_1_lb.arn
  port              = var.lb_https_listner_port
  protocol          = var.lb_https_listner_protocol
  ssl_policy        = "ELBSecurityPolicy-FS-1-2-Res-2019-08"
  certificate_arn   = var.demoCar_1_acm_arn

  default_action {
    type             = var.lb_listner_default_action
    target_group_arn = var.lb_target_group_arn
  }
}
*/

# HTTPS listener block is disabled for jenkinsDemoGitea (no Route 53 or ACM certificate used).
# Uncomment and configure if HTTPS is required in future iterations.