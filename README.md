<p align="center">
  <a href="https://aircloud.com.pl"><img src=".github/assets/banner.png" alt="AIRCLOUD: DevOps, cloud and AI engineering" width="100%"></a>
</p>

# aws-alb-module

**AWS Application Load Balancer (layer 7) Terraform module — target groups and listeners, aws 6.x, CI-validated.**

[![CI](https://github.com/AIRCLOUD-PL/aws-alb-module/actions/workflows/ci.yml/badge.svg)](https://github.com/AIRCLOUD-PL/aws-alb-module/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Release](https://img.shields.io/github/v/release/AIRCLOUD-PL/aws-alb-module?sort=semver)](https://github.com/AIRCLOUD-PL/aws-alb-module/releases)

This Terraform module creates a layer 7 AWS Application Load Balancer (`aws_lb`, `load_balancer_type = "application"`), its target groups (`aws_lb_target_group`) and its listeners (`aws_lb_listener`), each listener's default action being a forward, redirect or fixed response.

## Features

- **One ALB, any number of target groups and listeners**: `target_groups` and `listeners` are maps keyed by a logical name, so one module call can describe a whole routing setup.
- **Three listener default-action shapes**: `default_action_type` is `"forward"` (to a target group by `target_group_key`), `"redirect"` (e.g. HTTP → HTTPS) or `"fixed_response"` (a static response, no backend).
- **HTTPS enforced where it matters**: a listener with `protocol = "HTTPS"` must set both `certificate_arn` and `ssl_policy` — caught at `plan` time, not at `apply` against a real API.
- **No bundled security group**: the ALB's security groups are IDs you pass in (e.g. from the catalog's `aws-security-group-module`), so network exposure is reviewable as its own resource, not hidden inside this module.
- **Health checks and stickiness as first-class per-target-group settings**, with AWS provider defaults when omitted.

## Usage

Pin the module to a release tag:

```hcl
module "web_alb" {
  source = "git::https://github.com/AIRCLOUD-PL/aws-alb-module.git?ref=v1.0.0"

  name               = "web"
  vpc_id             = "vpc-0123456789abcdef0"
  subnet_ids         = ["subnet-aaa", "subnet-bbb"]
  security_group_ids = ["sg-0123456789abcdef0"]

  target_groups = {
    web = {
      port     = 80
      protocol = "HTTP"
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
```

All inputs and outputs are listed in the generated reference below ([Inputs](#inputs), [Outputs](#outputs)). Worked examples live in [`examples/`](examples/).

## Security Features

- **Deletion protection on by default**: `enable_deletion_protection` defaults to `true` — the caller must explicitly opt out.
- **Invalid headers dropped by default**: `drop_invalid_header_fields` defaults to `true`, matching AWS's own security guidance for internet-facing ALBs.
- **No implicit security group**: this module never creates a permissive default security group — callers must pass `security_group_ids` explicitly (see [`aws-security-group-module`](https://github.com/AIRCLOUD-PL/aws-security-group-module)).
- **HTTPS listeners can't be half-configured**: a listener can't declare `protocol = "HTTPS"` without both a certificate and an SSL policy, closing off the easy mistake of exposing TLS with the provider's permissive implicit default.
- **Tradeoff left to the caller**: `internal` defaults to `false` (internet-facing) — set it to `true` for a private, VPC-internal load balancer. This module does not guess at your network topology.

## Examples

See the [examples](./examples/) directory for complete usage examples:

- [Basic](./examples/basic/) — one target group, one HTTP listener forwarding to it.
- [Complete](./examples/complete/) — HTTP→HTTPS redirect, an HTTPS listener forwarding to an IP-type target group with stickiness, and a second HTTPS listener returning a static fixed response.

## Contributing

See the [catalog-wide contribution guide](https://github.com/AIRCLOUD-PL/.github/blob/main/.github/CONTRIBUTING.md) — this repo inherits it automatically and doesn't need its own copy.

## License

MIT — see [LICENSE](LICENSE).

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.5.0 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | ~> 6.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_aws"></a> [aws](#provider\_aws) | 6.75.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [aws_lb.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lb) | resource |
| [aws_lb_listener.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lb_listener) | resource |
| [aws_lb_target_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lb_target_group) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_drop_invalid_header_fields"></a> [drop\_invalid\_header\_fields](#input\_drop\_invalid\_header\_fields) | Whether the load balancer drops HTTP headers that don't conform to RFC 7230, instead of forwarding them. Defaults to true (AWS security best practice). | `bool` | `true` | no |
| <a name="input_enable_deletion_protection"></a> [enable\_deletion\_protection](#input\_enable\_deletion\_protection) | Whether to enable deletion protection on the load balancer. Defaults to true; the caller must explicitly opt out. | `bool` | `true` | no |
| <a name="input_enable_http2"></a> [enable\_http2](#input\_enable\_http2) | Whether HTTP/2 is enabled on the load balancer. | `bool` | `true` | no |
| <a name="input_idle_timeout"></a> [idle\_timeout](#input\_idle\_timeout) | Idle timeout, in seconds, for connections through the load balancer. | `number` | `60` | no |
| <a name="input_internal"></a> [internal](#input\_internal) | Whether the load balancer is internal (no public IP) rather than internet-facing. | `bool` | `false` | no |
| <a name="input_listeners"></a> [listeners](#input\_listeners) | Map of listeners to create, keyed by a logical name.<br/><br/>Each entry supports:<br/>- port                  (required) Port the listener listens on.<br/>- protocol              (required) "HTTP" or "HTTPS".<br/>- certificate\_arn       (optional, default null) ACM certificate ARN - required when protocol<br/>                         is "HTTPS".<br/>- ssl\_policy            (optional, default null) SSL policy name - required when protocol is<br/>                         "HTTPS".<br/>- default\_action\_type   (optional, default "forward") "forward", "redirect" or "fixed\_response".<br/>- target\_group\_key      (optional, default null) Key into var.target\_groups - required when<br/>                         default\_action\_type is "forward".<br/>- redirect              (optional, default null) Object with host, path, port, protocol, query,<br/>                         status\_code - required when default\_action\_type is "redirect".<br/>- fixed\_response        (optional, default null) Object with content\_type, message\_body,<br/>                         status\_code - required when default\_action\_type is "fixed\_response".<br/>- tags                  (optional, default {}) Additional tags merged with var.tags. | <pre>map(object({<br/>    port            = number<br/>    protocol        = string<br/>    certificate_arn = optional(string, null)<br/>    ssl_policy      = optional(string, null)<br/><br/>    default_action_type = optional(string, "forward")<br/>    target_group_key    = optional(string, null)<br/><br/>    redirect = optional(object({<br/>      host        = optional(string, "#{host}")<br/>      path        = optional(string, "/#{path}")<br/>      port        = optional(string, "#{port}")<br/>      protocol    = optional(string, "#{protocol}")<br/>      query       = optional(string, "#{query}")<br/>      status_code = optional(string, "HTTP_302")<br/>    }), null)<br/><br/>    fixed_response = optional(object({<br/>      content_type = string<br/>      message_body = optional(string, null)<br/>      status_code  = optional(string, "200")<br/>    }), null)<br/><br/>    tags = optional(map(string), {})<br/>  }))</pre> | `{}` | no |
| <a name="input_name"></a> [name](#input\_name) | Name of the Application Load Balancer. Used as the Name tag and as a prefix for related resources. | `string` | n/a | yes |
| <a name="input_security_group_ids"></a> [security\_group\_ids](#input\_security\_group\_ids) | Security group IDs attached to the load balancer. This module does not create its own<br/>security group - pass IDs created independently, e.g. with the aws-security-group-module<br/>catalog module, so the ALB's network exposure is reviewable on its own. | `list(string)` | n/a | yes |
| <a name="input_subnet_ids"></a> [subnet\_ids](#input\_subnet\_ids) | Subnet IDs the load balancer is placed in. AWS requires at least 2, in different Availability Zones. | `list(string)` | n/a | yes |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags applied to every resource created by this module, merged with each target group's/listener's own tags. | `map(string)` | `{}` | no |
| <a name="input_target_groups"></a> [target\_groups](#input\_target\_groups) | Map of target groups to create, keyed by a logical name.<br/><br/>Each entry supports:<br/>- port                  (required) Port targets receive traffic on.<br/>- protocol              (required) "HTTP" or "HTTPS" (this module is layer 7 only).<br/>- protocol\_version      (optional, default "HTTP1") "HTTP1", "HTTP2" or "GRPC".<br/>- target\_type           (optional, default "instance") "instance", "ip", "lambda" or "alb".<br/>- deregistration\_delay  (optional, default 300) Seconds to wait before deregistering a target.<br/>- health\_check          (optional) Object with enabled, path, port, protocol, healthy\_threshold,<br/>                         unhealthy\_threshold, timeout, interval, matcher. Unset fields keep AWS<br/>                         provider defaults.<br/>- stickiness            (optional, default null) Object with enabled, type ("lb\_cookie" or<br/>                         "app\_cookie"), cookie\_duration. Omit for no stickiness.<br/>- tags                  (optional, default {}) Additional tags merged with var.tags. | <pre>map(object({<br/>    port             = number<br/>    protocol         = string<br/>    protocol_version = optional(string, "HTTP1")<br/>    target_type      = optional(string, "instance")<br/><br/>    deregistration_delay = optional(number, 300)<br/><br/>    health_check = optional(object({<br/>      enabled             = optional(bool, true)<br/>      path                = optional(string, "/")<br/>      port                = optional(string, "traffic-port")<br/>      protocol            = optional(string, "HTTP")<br/>      healthy_threshold   = optional(number, 3)<br/>      unhealthy_threshold = optional(number, 3)<br/>      timeout             = optional(number, 5)<br/>      interval            = optional(number, 30)<br/>      matcher             = optional(string, "200")<br/>    }), {})<br/><br/>    stickiness = optional(object({<br/>      enabled         = optional(bool, true)<br/>      type            = optional(string, "lb_cookie")<br/>      cookie_duration = optional(number, 86400)<br/>    }), null)<br/><br/>    tags = optional(map(string), {})<br/>  }))</pre> | `{}` | no |
| <a name="input_vpc_id"></a> [vpc\_id](#input\_vpc\_id) | VPC ID the load balancer's target groups are created in. All target\_groups must belong to this VPC. | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_lb_arn"></a> [lb\_arn](#output\_lb\_arn) | ARN of the load balancer. |
| <a name="output_lb_arn_suffix"></a> [lb\_arn\_suffix](#output\_lb\_arn\_suffix) | ARN suffix of the load balancer, for use in CloudWatch metric dimensions. |
| <a name="output_lb_dns_name"></a> [lb\_dns\_name](#output\_lb\_dns\_name) | DNS name of the load balancer. |
| <a name="output_lb_zone_id"></a> [lb\_zone\_id](#output\_lb\_zone\_id) | Canonical hosted zone ID of the load balancer, for Route 53 alias records. |
| <a name="output_listener_arns"></a> [listener\_arns](#output\_listener\_arns) | Map of logical listener name to its ARN. |
| <a name="output_target_group_arn_suffixes"></a> [target\_group\_arn\_suffixes](#output\_target\_group\_arn\_suffixes) | Map of logical target group name to its ARN suffix, for use in CloudWatch metric dimensions. |
| <a name="output_target_group_arns"></a> [target\_group\_arns](#output\_target\_group\_arns) | Map of logical target group name to its ARN. |
<!-- END_TF_DOCS -->
