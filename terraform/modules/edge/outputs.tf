output "alb_security_group_id" {
  value = aws_security_group.alb_from_cloudfront.id
}

output "web_acl_arn" {
  value = aws_wafv2_web_acl.this.arn
}

output "cloudfront_domain_name" {
  value = try(aws_cloudfront_distribution.this[0].domain_name, null)
}
