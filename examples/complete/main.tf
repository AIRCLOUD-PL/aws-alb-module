# Each example must independently pass `terraform init -backend=false && terraform validate`
# - this catalog's shared CI only validates the module root, not examples/, so this
# is the only check that catches an example going stale. No real credentials needed.

terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = "eu-west-1"
}

# HTTP listener that only redirects to HTTPS, and an HTTPS listener that
# forwards to a target group with stickiness enabled - a common public-web
# pattern. A third listener returns a static fixed_response for a health
# path that shouldn't reach any backend target.
module "this" {
  source = "../../"

  name               = "example-complete"
  internal           = false
  vpc_id             = "vpc-0123456789abcdef0"
  subnet_ids         = ["subnet-0123456789abcdef0", "subnet-0123456789abcdef1", "subnet-0123456789abcdef2"]
  security_group_ids = ["sg-0123456789abcdef0"]

  target_groups = {
    app = {
      port             = 8080
      protocol         = "HTTP"
      protocol_version = "HTTP1"
      target_type      = "ip"

      health_check = {
        path                = "/healthz"
        healthy_threshold   = 2
        unhealthy_threshold = 2
        interval            = 15
        timeout             = 5
        matcher             = "200-299"
      }

      stickiness = {
        enabled         = true
        type            = "lb_cookie"
        cookie_duration = 3600
      }
    }
  }

  listeners = {
    http_redirect = {
      port     = 80
      protocol = "HTTP"

      default_action_type = "redirect"
      redirect = {
        protocol    = "HTTPS"
        port        = "443"
        status_code = "HTTP_301"
      }
    }

    https = {
      port            = 443
      protocol        = "HTTPS"
      certificate_arn = "arn:aws:acm:eu-west-1:123456789012:certificate/00000000-0000-0000-0000-000000000000"
      ssl_policy      = "ELBSecurityPolicy-TLS13-1-2-2021-06"

      default_action_type = "forward"
      target_group_key    = "app"
    }

    maintenance = {
      port            = 8443
      protocol        = "HTTPS"
      certificate_arn = "arn:aws:acm:eu-west-1:123456789012:certificate/00000000-0000-0000-0000-000000000000"
      ssl_policy      = "ELBSecurityPolicy-TLS13-1-2-2021-06"

      default_action_type = "fixed_response"
      fixed_response = {
        content_type = "text/plain"
        message_body = "Under maintenance"
        status_code  = "503"
      }
    }
  }

  enable_deletion_protection = true
  tags = {
    Environment = "production"
  }
}
