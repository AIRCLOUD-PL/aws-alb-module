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

module "this" {
  source = "../../"

  name               = "example-web"
  vpc_id             = "vpc-0123456789abcdef0"
  subnet_ids         = ["subnet-0123456789abcdef0", "subnet-0123456789abcdef1"]
  security_group_ids = ["sg-0123456789abcdef0"]

  target_groups = {
    web = {
      port     = 80
      protocol = "HTTP"

      health_check = {
        path = "/healthz"
      }
    }
  }

  listeners = {
    http = {
      port             = 80
      protocol         = "HTTP"
      target_group_key = "web"
    }
  }
}
