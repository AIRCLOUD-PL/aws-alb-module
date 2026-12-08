# AWS ALB Module Outputs
#
# Never output a secret value, even marked `sensitive = true`, unless the
# caller genuinely cannot get it any other way. An identifier (ARN, ID,
# self_link) is almost always enough - prefer that to re-exposing a value
# through Terraform state readers that don't need it.

output "lb_arn" {
  description = "ARN of the load balancer."
  value       = aws_lb.this.arn
}

output "lb_arn_suffix" {
  description = "ARN suffix of the load balancer, for use in CloudWatch metric dimensions."
  value       = aws_lb.this.arn_suffix
}

output "lb_dns_name" {
  description = "DNS name of the load balancer."
  value       = aws_lb.this.dns_name
}

output "lb_zone_id" {
  description = "Canonical hosted zone ID of the load balancer, for Route 53 alias records."
  value       = aws_lb.this.zone_id
}

output "target_group_arns" {
  description = "Map of logical target group name to its ARN."
  value       = { for k, tg in aws_lb_target_group.this : k => tg.arn }
}

output "target_group_arn_suffixes" {
  description = "Map of logical target group name to its ARN suffix, for use in CloudWatch metric dimensions."
  value       = { for k, tg in aws_lb_target_group.this : k => tg.arn_suffix }
}

output "listener_arns" {
  description = "Map of logical listener name to its ARN."
  value       = { for k, l in aws_lb_listener.this : k => l.arn }
}
