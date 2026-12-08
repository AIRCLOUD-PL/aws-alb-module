# AWS ALB Module Variables
#
# Conventions this catalog follows:
# - A map(object(...)) keyed by a logical name, not a list, for anything the
#   caller might have more than one of - stable keys survive reordering.
# - Validate enums (`validation { condition = contains([...], var.x) }`) instead
#   of discovering a typo at `apply` time against a real API.

variable "name" {
  description = "Name of the Application Load Balancer. Used as the Name tag and as a prefix for related resources."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9-]{1,32}$", var.name))
    error_message = "name must be 1-32 characters: letters, numbers and hyphens only (AWS aws_lb name length limit)."
  }
}

variable "internal" {
  description = "Whether the load balancer is internal (no public IP) rather than internet-facing."
  type        = bool
  default     = false
}

variable "vpc_id" {
  description = "VPC ID the load balancer's target groups are created in. All target_groups must belong to this VPC."
  type        = string
}

variable "subnet_ids" {
  description = "Subnet IDs the load balancer is placed in. AWS requires at least 2, in different Availability Zones."
  type        = list(string)

  validation {
    condition     = length(var.subnet_ids) >= 2
    error_message = "subnet_ids must contain at least 2 subnets (ALB requires subnets in at least 2 distinct Availability Zones)."
  }
}

variable "security_group_ids" {
  description = <<-EOT
    Security group IDs attached to the load balancer. This module does not create its own
    security group - pass IDs created independently, e.g. with the aws-security-group-module
    catalog module, so the ALB's network exposure is reviewable on its own.
  EOT
  type        = list(string)

  validation {
    condition     = length(var.security_group_ids) > 0
    error_message = "At least one security_group_id must be provided."
  }
}

variable "target_groups" {
  description = <<-EOT
    Map of target groups to create, keyed by a logical name.

    Each entry supports:
    - port                  (required) Port targets receive traffic on.
    - protocol              (required) "HTTP" or "HTTPS" (this module is layer 7 only).
    - protocol_version      (optional, default "HTTP1") "HTTP1", "HTTP2" or "GRPC".
    - target_type           (optional, default "instance") "instance", "ip", "lambda" or "alb".
    - deregistration_delay  (optional, default 300) Seconds to wait before deregistering a target.
    - health_check          (optional) Object with enabled, path, port, protocol, healthy_threshold,
                             unhealthy_threshold, timeout, interval, matcher. Unset fields keep AWS
                             provider defaults.
    - stickiness            (optional, default null) Object with enabled, type ("lb_cookie" or
                             "app_cookie"), cookie_duration. Omit for no stickiness.
    - tags                  (optional, default {}) Additional tags merged with var.tags.
  EOT
  type = map(object({
    port             = number
    protocol         = string
    protocol_version = optional(string, "HTTP1")
    target_type      = optional(string, "instance")

    deregistration_delay = optional(number, 300)

    health_check = optional(object({
      enabled             = optional(bool, true)
      path                = optional(string, "/")
      port                = optional(string, "traffic-port")
      protocol            = optional(string, "HTTP")
      healthy_threshold   = optional(number, 3)
      unhealthy_threshold = optional(number, 3)
      timeout             = optional(number, 5)
      interval            = optional(number, 30)
      matcher             = optional(string, "200")
    }), {})

    stickiness = optional(object({
      enabled         = optional(bool, true)
      type            = optional(string, "lb_cookie")
      cookie_duration = optional(number, 86400)
    }), null)

    tags = optional(map(string), {})
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, tg in var.target_groups : contains(["HTTP", "HTTPS"], tg.protocol)
    ])
    error_message = "Each target group's protocol must be \"HTTP\" or \"HTTPS\" (this module targets layer 7 only)."
  }

  validation {
    condition = alltrue([
      for k, tg in var.target_groups : contains(["HTTP1", "HTTP2", "GRPC"], tg.protocol_version)
    ])
    error_message = "Each target group's protocol_version must be \"HTTP1\", \"HTTP2\" or \"GRPC\"."
  }

  validation {
    condition = alltrue([
      for k, tg in var.target_groups : contains(["instance", "ip", "lambda", "alb"], tg.target_type)
    ])
    error_message = "Each target group's target_type must be \"instance\", \"ip\", \"lambda\" or \"alb\"."
  }

  validation {
    condition = alltrue([
      for k, tg in var.target_groups : tg.stickiness == null ? true : contains(["lb_cookie", "app_cookie"], tg.stickiness.type)
    ])
    error_message = "Each target group's stickiness.type, when set, must be \"lb_cookie\" or \"app_cookie\"."
  }
}

variable "listeners" {
  description = <<-EOT
    Map of listeners to create, keyed by a logical name.

    Each entry supports:
    - port                  (required) Port the listener listens on.
    - protocol              (required) "HTTP" or "HTTPS".
    - certificate_arn       (optional, default null) ACM certificate ARN - required when protocol
                             is "HTTPS".
    - ssl_policy            (optional, default null) SSL policy name - required when protocol is
                             "HTTPS".
    - default_action_type   (optional, default "forward") "forward", "redirect" or "fixed_response".
    - target_group_key      (optional, default null) Key into var.target_groups - required when
                             default_action_type is "forward".
    - redirect              (optional, default null) Object with host, path, port, protocol, query,
                             status_code - required when default_action_type is "redirect".
    - fixed_response        (optional, default null) Object with content_type, message_body,
                             status_code - required when default_action_type is "fixed_response".
    - tags                  (optional, default {}) Additional tags merged with var.tags.
  EOT
  type = map(object({
    port            = number
    protocol        = string
    certificate_arn = optional(string, null)
    ssl_policy      = optional(string, null)

    default_action_type = optional(string, "forward")
    target_group_key    = optional(string, null)

    redirect = optional(object({
      host        = optional(string, "#{host}")
      path        = optional(string, "/#{path}")
      port        = optional(string, "#{port}")
      protocol    = optional(string, "#{protocol}")
      query       = optional(string, "#{query}")
      status_code = optional(string, "HTTP_302")
    }), null)

    fixed_response = optional(object({
      content_type = string
      message_body = optional(string, null)
      status_code  = optional(string, "200")
    }), null)

    tags = optional(map(string), {})
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, l in var.listeners : contains(["HTTP", "HTTPS"], l.protocol)
    ])
    error_message = "Each listener's protocol must be \"HTTP\" or \"HTTPS\"."
  }

  validation {
    condition = alltrue([
      for k, l in var.listeners : contains(["forward", "redirect", "fixed_response"], l.default_action_type)
    ])
    error_message = "Each listener's default_action_type must be \"forward\", \"redirect\" or \"fixed_response\"."
  }

  validation {
    condition = alltrue([
      for k, l in var.listeners : l.protocol != "HTTPS" || (l.certificate_arn != null && l.ssl_policy != null)
    ])
    error_message = "Listeners with protocol = \"HTTPS\" must set both certificate_arn and ssl_policy."
  }

  validation {
    condition = alltrue([
      for k, l in var.listeners : l.default_action_type != "forward" || l.target_group_key != null
    ])
    error_message = "Listeners with default_action_type = \"forward\" must set target_group_key."
  }

  validation {
    condition = alltrue([
      for k, l in var.listeners : l.default_action_type != "redirect" || l.redirect != null
    ])
    error_message = "Listeners with default_action_type = \"redirect\" must set redirect."
  }

  validation {
    condition = alltrue([
      for k, l in var.listeners : l.default_action_type != "fixed_response" || l.fixed_response != null
    ])
    error_message = "Listeners with default_action_type = \"fixed_response\" must set fixed_response."
  }
}

variable "enable_deletion_protection" {
  description = "Whether to enable deletion protection on the load balancer. Defaults to true; the caller must explicitly opt out."
  type        = bool
  default     = true
}

variable "drop_invalid_header_fields" {
  description = "Whether the load balancer drops HTTP headers that don't conform to RFC 7230, instead of forwarding them. Defaults to true (AWS security best practice)."
  type        = bool
  default     = true
}

variable "enable_http2" {
  description = "Whether HTTP/2 is enabled on the load balancer."
  type        = bool
  default     = true
}

variable "idle_timeout" {
  description = "Idle timeout, in seconds, for connections through the load balancer."
  type        = number
  default     = 60
}

variable "tags" {
  description = "Tags applied to every resource created by this module, merged with each target group's/listener's own tags."
  type        = map(string)
  default     = {}
}
