# AWS ALB Module
# Creates a layer 7 Application Load Balancer, its target groups (map keyed
# by logical name) and its listeners (map keyed by logical name), each
# listener's default action being a forward, redirect or fixed_response.

locals {
  tags = merge(var.tags, {
    Name = var.name
  })
}

resource "aws_lb" "this" {
  name               = var.name
  internal           = var.internal
  load_balancer_type = "application"
  security_groups    = var.security_group_ids
  subnets            = var.subnet_ids

  enable_deletion_protection = var.enable_deletion_protection
  drop_invalid_header_fields = var.drop_invalid_header_fields
  enable_http2               = var.enable_http2
  idle_timeout               = var.idle_timeout

  tags = local.tags
}

resource "aws_lb_target_group" "this" {
  for_each = var.target_groups

  name   = "${var.name}-${each.key}"
  vpc_id = var.vpc_id

  port             = each.value.port
  protocol         = each.value.protocol
  protocol_version = each.value.protocol_version
  target_type      = each.value.target_type

  deregistration_delay = each.value.deregistration_delay

  health_check {
    enabled             = each.value.health_check.enabled
    path                = each.value.health_check.path
    port                = each.value.health_check.port
    protocol            = each.value.health_check.protocol
    healthy_threshold   = each.value.health_check.healthy_threshold
    unhealthy_threshold = each.value.health_check.unhealthy_threshold
    timeout             = each.value.health_check.timeout
    interval            = each.value.health_check.interval
    matcher             = each.value.health_check.matcher
  }

  dynamic "stickiness" {
    for_each = each.value.stickiness != null ? [each.value.stickiness] : []

    content {
      enabled         = stickiness.value.enabled
      type            = stickiness.value.type
      cookie_duration = stickiness.value.cookie_duration
    }
  }

  tags = merge(local.tags, each.value.tags, {
    Name = "${var.name}-${each.key}"
  })

  # AWS replaces (not updates in place) a target group whose port/protocol/
  # vpc_id/target_type changed, so Terraform must create the replacement
  # before destroying the one still attached to a listener.
  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_lb_listener" "this" {
  for_each = var.listeners

  load_balancer_arn = aws_lb.this.arn
  port              = each.value.port
  protocol          = each.value.protocol
  certificate_arn   = each.value.certificate_arn
  ssl_policy        = each.value.ssl_policy

  default_action {
    type             = each.value.default_action_type
    target_group_arn = each.value.default_action_type == "forward" ? aws_lb_target_group.this[each.value.target_group_key].arn : null

    dynamic "redirect" {
      for_each = each.value.default_action_type == "redirect" ? [each.value.redirect] : []

      content {
        host        = redirect.value.host
        path        = redirect.value.path
        port        = redirect.value.port
        protocol    = redirect.value.protocol
        query       = redirect.value.query
        status_code = redirect.value.status_code
      }
    }

    dynamic "fixed_response" {
      for_each = each.value.default_action_type == "fixed_response" ? [each.value.fixed_response] : []

      content {
        content_type = fixed_response.value.content_type
        message_body = fixed_response.value.message_body
        status_code  = fixed_response.value.status_code
      }
    }
  }

  tags = merge(local.tags, each.value.tags, {
    Name = "${var.name}-${each.key}"
  })
}
