output "vpn_endpoint_id" {
  value       = aws_ec2_client_vpn_endpoint.main.id
  description = "ID of the Client VPN endpoint"
}

output "vpn_endpoint_arn" {
  value       = aws_ec2_client_vpn_endpoint.main.arn
  description = "ARN of the Client VPN endpoint"
}

output "vpn_endpoint_dns_name" {
  value       = aws_ec2_client_vpn_endpoint.main.dns_name
  description = "DNS name of the Client VPN endpoint"
}

output "client_cidr_block" {
  value       = aws_ec2_client_vpn_endpoint.main.client_cidr_block
  description = "CIDR block for VPN clients"
}

output "server_certificate_arn" {
  value       = aws_acm_certificate.server.arn
  description = "ARN of the server certificate"
}

output "client_ca_certificate_arn" {
  value       = aws_acm_certificate.client_ca.arn
  description = "ARN of the client CA certificate"
}

output "client_ca_certificate_pem" {
  value       = tls_self_signed_cert.client_ca.cert_pem
  description = "PEM-encoded client CA certificate"
  sensitive   = true
}

output "client_ca_private_key_pem" {
  value       = tls_private_key.client_ca.private_key_pem
  description = "PEM-encoded client CA private key"
  sensitive   = true
}

output "security_group_id" {
  value       = var.create_security_group ? aws_security_group.vpn[0].id : null
  description = "ID of the VPN security group (if created)"
}

output "cloudwatch_log_group_name" {
  value       = var.enable_connection_logging ? aws_cloudwatch_log_group.vpn[0].name : null
  description = "Name of the CloudWatch log group (if logging enabled)"
}

output "network_association_ids" {
  value       = [for assoc in aws_ec2_client_vpn_network_association.main : assoc.id]
  description = "List of VPN network association IDs"
}

output "authorization_rule_ids" {
  value       = [for rule in aws_ec2_client_vpn_authorization_rule.main : rule.id]
  description = "List of VPN authorization rule IDs"
}
