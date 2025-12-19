# terraform-vpn

Terraform module for deploying AWS Client VPN with certificate-based authentication.

## Overview

Creates a complete Client VPN infrastructure:
- AWS Client VPN endpoint with certificate authentication
- Automatic TLS certificate generation (CA and server certs)
- VPN network associations with specified subnets
- Configurable authorization rules
- Optional CloudWatch logging
- Split tunnel support
- Self-service portal

## Requirements

| Name | Version |
|------|---------|
| terraform | >= 1.1.7, < 2.0.0 |
| aws | >= 5.39.0, < 7.0.0 |
| tls | ~> 4.1.0 |

## Usage

### Basic VPN Setup

```hcl
module "vpn" {
  source = "git::https://github.com/katn-solutions/terraform-vpn.git//v0?ref=v1.0.0"

  organization = "myorg"
  cluster_name = "prod-cluster"
  environment  = "prod"

  vpc_id            = "vpc-12345678"
  subnet_ids        = ["subnet-12345678", "subnet-87654321"]
  client_cidr_block = "10.100.0.0/16"

  authorization_rules = [
    "10.0.0.0/16",  # Allow access to VPC CIDR
  ]

  cert_organization = "MyOrg Security"
}
```

### VPN with Custom DNS and Logging

```hcl
module "vpn" {
  source = "git::https://github.com/katn-solutions/terraform-vpn.git//v0?ref=v1.0.0"

  organization = "myorg"
  cluster_name = "prod"
  environment  = "prod"

  vpc_id            = "vpc-12345678"
  subnet_ids        = ["subnet-12345678", "subnet-87654321"]
  client_cidr_block = "10.200.100.0/22"

  authorization_rules = [
    "10.200.0.0/16",     # VPC CIDR
    "10.201.0.0/16",     # Peered VPC
  ]

  dns_servers               = ["10.200.0.2", "169.254.169.253"]
  enable_connection_logging = true
  log_retention_days        = 90

  cert_organization = "MyOrg Security"
  transport_protocol = "udp"
}
```

### VPN with TCP and No Split Tunnel

```hcl
module "vpn" {
  source = "git::https://github.com/katn-solutions/terraform-vpn.git//v0?ref=v1.0.0"

  organization = "myorg"
  cluster_name = "prod"
  environment  = "prod"

  vpc_id            = "vpc-12345678"
  subnet_ids        = ["subnet-12345678"]
  client_cidr_block = "192.168.100.0/22"

  authorization_rules = ["0.0.0.0/0"]  # All traffic through VPN

  enable_split_tunnel = false  # Route all client traffic through VPN
  transport_protocol  = "tcp"  # Use TCP instead of UDP

  cert_organization = "MyOrg"
}
```

## Inputs

### Required Variables

- `organization` - Organization name for resource naming
- `cluster_name` - Name of the cluster
- `environment` - Environment (dev/staging/prod)
- `vpc_id` - ID of the VPC
- `subnet_ids` - List of subnet IDs to associate with VPN
- `client_cidr_block` - CIDR block for VPN clients
- `authorization_rules` - List of CIDR blocks to authorize for access
- `cert_organization` - Organization name for certificates

### Optional Variables

- `authorize_all_groups` - Authorize all groups (default: true)
- `enable_split_tunnel` - Enable split tunnel (default: true)
- `enable_self_service_portal` - Enable self-service portal (default: true)
- `dns_servers` - DNS servers for VPN clients (default: [])
- `transport_protocol` - tcp or udp (default: "udp")
- `session_timeout_hours` - Session timeout 8-168 hours (default: 24)
- `vpn_description` - Description for VPN endpoint (default: "")
- `enable_connection_logging` - Enable CloudWatch logging (default: false)
- `log_retention_days` - Log retention in days (default: 30)
- `cert_common_name_prefix` - Certificate CN prefix (default: auto-generated)
- `cert_key_bits` - RSA key size: 2048 or 4096 (default: 2048)
- `cert_validity_hours` - Certificate validity (default: 87600 = 10 years)
- `create_security_group` - Create VPN security group (default: false)
- `tags` - Additional resource tags (default: {})

## Outputs

- `vpn_endpoint_id` - ID of the Client VPN endpoint
- `vpn_endpoint_arn` - ARN of the Client VPN endpoint
- `vpn_endpoint_dns_name` - DNS name of the VPN endpoint
- `client_cidr_block` - CIDR block for VPN clients
- `server_certificate_arn` - ARN of the server certificate
- `client_ca_certificate_arn` - ARN of the client CA certificate
- `client_ca_certificate_pem` - PEM-encoded client CA cert (sensitive)
- `client_ca_private_key_pem` - PEM-encoded CA private key (sensitive)
- `security_group_id` - ID of VPN security group (if created)
- `cloudwatch_log_group_name` - CloudWatch log group name (if enabled)
- `network_association_ids` - List of network association IDs
- `authorization_rule_ids` - List of authorization rule IDs

## Certificate Management

The module automatically generates:
1. **Client CA Certificate** - Used to sign client certificates
2. **Server Certificate** - Used by the VPN endpoint

### Generating Client Certificates

After deployment, use the CA certificate to generate client certificates:

```bash
# Export CA certificate and key from Terraform outputs
terraform output -raw client_ca_certificate_pem > ca.crt
terraform output -raw client_ca_private_key_pem > ca.key

# Generate client key
openssl genrsa -out client.key 2048

# Generate client certificate request
openssl req -new -key client.key -out client.csr \
  -subj "/CN=user@example.com/O=MyOrg"

# Sign client certificate with CA
openssl x509 -req -in client.csr -CA ca.crt -CAkey ca.key \
  -CAcreateserial -out client.crt -days 365

# Download VPN client configuration from AWS Console
# Import client.crt and client.key into VPN client
```

## Networking

### Split Tunnel (Recommended)
When `enable_split_tunnel = true`:
- Only traffic to `authorization_rules` CIDRs routes through VPN
- Internet traffic uses client's local connection
- Better performance, lower VPN bandwidth costs

### Full Tunnel
When `enable_split_tunnel = false`:
- All client traffic routes through VPN
- Provides full network isolation
- Higher VPN bandwidth usage

## Security

- Certificate-based authentication (mutual TLS)
- Configurable authorization rules per CIDR
- Optional CloudWatch logging for compliance
- Self-signed certificates (suitable for internal use)
- Consider using AWS Certificate Manager Private CA for production

## Cost Optimization

Client VPN costs:
- $0.10/hour per endpoint connection
- $0.05/hour per subnet association
- Data transfer charges apply

To minimize costs:
- Use split tunnel to reduce data transfer
- Associate only necessary subnets
- Monitor connection usage

## License

Copyright © 2025 KATN Solutions. All rights reserved.
