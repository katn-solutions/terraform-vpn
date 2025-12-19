# Local variables
locals {
  vpn_name = "${var.organization}-vpn-${var.cluster_name}-${var.environment}"

  common_tags = merge(
    {
      Organization = var.organization
      Cluster      = var.cluster_name
      Environment  = var.environment
      Service      = "vpn"
    },
    var.tags
  )

  # Common name for certificates
  cert_common_name_prefix = var.cert_common_name_prefix != "" ? var.cert_common_name_prefix : "vpn.${var.environment}.${var.organization}"
}

# Generate CA private key for client certificates
resource "tls_private_key" "client_ca" {
  algorithm = "RSA"
  rsa_bits  = var.cert_key_bits
}

# Generate CA certificate for client authentication
resource "tls_self_signed_cert" "client_ca" {
  private_key_pem = tls_private_key.client_ca.private_key_pem

  subject {
    common_name  = "${local.cert_common_name_prefix}.client-ca"
    organization = var.cert_organization
  }

  validity_period_hours = var.cert_validity_hours
  is_ca_certificate     = true

  allowed_uses = [
    "cert_signing",
    "crl_signing",
  ]
}

# Import client CA certificate to ACM
resource "aws_acm_certificate" "client_ca" {
  private_key      = tls_private_key.client_ca.private_key_pem
  certificate_body = tls_self_signed_cert.client_ca.cert_pem

  tags = merge(local.common_tags, {
    Name = "${local.vpn_name}-client-ca"
  })
}

# Generate server private key
resource "tls_private_key" "server" {
  algorithm = "RSA"
  rsa_bits  = var.cert_key_bits
}

# Generate server certificate signing request
resource "tls_cert_request" "server" {
  private_key_pem = tls_private_key.server.private_key_pem

  subject {
    common_name  = "${local.cert_common_name_prefix}.server"
    organization = var.cert_organization
  }
}

# Sign server certificate with client CA
resource "tls_locally_signed_cert" "server" {
  cert_request_pem   = tls_cert_request.server.cert_request_pem
  ca_private_key_pem = tls_private_key.client_ca.private_key_pem
  ca_cert_pem        = tls_self_signed_cert.client_ca.cert_pem

  validity_period_hours = var.cert_validity_hours

  allowed_uses = [
    "key_encipherment",
    "digital_signature",
    "server_auth",
  ]
}

# Import server certificate to ACM
resource "aws_acm_certificate" "server" {
  private_key       = tls_private_key.server.private_key_pem
  certificate_body  = tls_locally_signed_cert.server.cert_pem
  certificate_chain = tls_self_signed_cert.client_ca.cert_pem

  tags = merge(local.common_tags, {
    Name = "${local.vpn_name}-server"
  })
}

# Client VPN Endpoint
resource "aws_ec2_client_vpn_endpoint" "main" {
  description            = var.vpn_description != "" ? var.vpn_description : local.vpn_name
  server_certificate_arn = aws_acm_certificate.server.arn
  client_cidr_block      = var.client_cidr_block
  vpc_id                 = var.vpc_id
  self_service_portal    = var.enable_self_service_portal ? "enabled" : "disabled"
  split_tunnel           = var.enable_split_tunnel
  dns_servers            = var.dns_servers
  transport_protocol     = var.transport_protocol
  session_timeout_hours  = var.session_timeout_hours

  authentication_options {
    type                       = "certificate-authentication"
    root_certificate_chain_arn = aws_acm_certificate.client_ca.arn
  }

  connection_log_options {
    enabled               = var.enable_connection_logging
    cloudwatch_log_group  = var.enable_connection_logging ? aws_cloudwatch_log_group.vpn[0].name : null
    cloudwatch_log_stream = var.enable_connection_logging ? aws_cloudwatch_log_stream.vpn[0].name : null
  }

  tags = merge(local.common_tags, {
    Name = local.vpn_name
  })
}

# CloudWatch Log Group for VPN connection logs
resource "aws_cloudwatch_log_group" "vpn" {
  count             = var.enable_connection_logging ? 1 : 0
  name              = "/aws/vpn/${local.vpn_name}"
  retention_in_days = var.log_retention_days

  tags = local.common_tags
}

# CloudWatch Log Stream
resource "aws_cloudwatch_log_stream" "vpn" {
  count          = var.enable_connection_logging ? 1 : 0
  name           = "connections"
  log_group_name = aws_cloudwatch_log_group.vpn[0].name
}

# VPN Network Associations
resource "aws_ec2_client_vpn_network_association" "main" {
  for_each               = toset(var.subnet_ids)
  client_vpn_endpoint_id = aws_ec2_client_vpn_endpoint.main.id
  subnet_id              = each.value
}

# VPN Authorization Rules
resource "aws_ec2_client_vpn_authorization_rule" "main" {
  for_each               = toset(var.authorization_rules)
  client_vpn_endpoint_id = aws_ec2_client_vpn_endpoint.main.id
  target_network_cidr    = each.value
  authorize_all_groups   = var.authorize_all_groups
  description            = "Allow access to ${each.value}"
}

# Security Group for VPN endpoint
resource "aws_security_group" "vpn" {
  count       = var.create_security_group ? 1 : 0
  name        = "${local.vpn_name}-sg"
  description = "Security group for VPN endpoint"
  vpc_id      = var.vpc_id

  ingress {
    description = "VPN ingress"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Allow all outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name = "${local.vpn_name}-sg"
  })
}
