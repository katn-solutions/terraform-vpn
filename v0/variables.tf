variable "organization" {
  type        = string
  description = "Organization name for resource naming"
}

variable "cluster_name" {
  type        = string
  description = "Name of the cluster"
}

variable "environment" {
  type        = string
  description = "Environment (dev/staging/prod)"
}

variable "vpc_id" {
  type        = string
  description = "ID of the VPC"
}

variable "subnet_ids" {
  type        = list(string)
  description = "List of subnet IDs to associate with the VPN endpoint"
}

variable "client_cidr_block" {
  type        = string
  description = "CIDR block for VPN clients"
}

variable "authorization_rules" {
  type        = list(string)
  description = "List of CIDR blocks to authorize for VPN access"
}

variable "authorize_all_groups" {
  type        = bool
  description = "Whether to authorize all groups"
  default     = true
}

variable "enable_split_tunnel" {
  type        = bool
  description = "Enable split tunnel for VPN"
  default     = true
}

variable "enable_self_service_portal" {
  type        = bool
  description = "Enable self-service portal"
  default     = true
}

variable "dns_servers" {
  type        = list(string)
  description = "DNS servers for VPN clients"
  default     = []
}

variable "transport_protocol" {
  type        = string
  description = "Transport protocol for VPN (tcp or udp)"
  default     = "udp"
  validation {
    condition     = contains(["tcp", "udp"], var.transport_protocol)
    error_message = "transport_protocol must be either 'tcp' or 'udp'"
  }
}

variable "session_timeout_hours" {
  type        = number
  description = "VPN session timeout in hours"
  default     = 24
  validation {
    condition     = var.session_timeout_hours >= 8 && var.session_timeout_hours <= 168
    error_message = "session_timeout_hours must be between 8 and 168 hours"
  }
}

variable "vpn_description" {
  type        = string
  description = "Description for the VPN endpoint"
  default     = ""
}

variable "enable_connection_logging" {
  type        = bool
  description = "Enable connection logging to CloudWatch"
  default     = false
}

variable "log_retention_days" {
  type        = number
  description = "CloudWatch log retention in days"
  default     = 30
}

variable "create_security_group" {
  type        = bool
  description = "Create a security group for the VPN endpoint"
  default     = false
}

# Certificate variables
variable "cert_organization" {
  type        = string
  description = "Organization name for certificates"
}

variable "cert_common_name_prefix" {
  type        = string
  description = "Common name prefix for certificates (defaults to vpn.{environment}.{organization})"
  default     = ""
}

variable "cert_key_bits" {
  type        = number
  description = "RSA key size in bits"
  default     = 2048
  validation {
    condition     = contains([2048, 4096], var.cert_key_bits)
    error_message = "cert_key_bits must be either 2048 or 4096"
  }
}

variable "cert_validity_hours" {
  type        = number
  description = "Certificate validity period in hours"
  default     = 87600 # 10 years
}

variable "tags" {
  type        = map(string)
  description = "Additional tags for resources"
  default     = {}
}
