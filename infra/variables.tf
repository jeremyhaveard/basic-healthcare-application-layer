# Variables for Healthcare Application Infrastructure

variable "environment" {
  description = "Environment name (dev, qa, prod)"
  type        = string
  default     = "prod"

  validation {
    condition     = contains(["dev", "qa", "prod"], var.environment)
    error_message = "Environment must be one of: dev, qa, prod."
  }
}

variable "location" {
  description = "The Azure region where resources will be created"
  type        = string
  default     = "East US"
}

variable "project_name" {
  description = "Name of the project"
  type        = string
  default     = "healthcare"
}

# Environment-specific configurations
variable "environment_configs" {
  description = "Environment-specific configuration settings"
  type = map(object({
    api_management_sku          = string
    storage_account_replication = string
    enable_backups              = bool
    log_retention_days          = number
  }))

  default = {
    dev = {
      api_management_sku          = "Developer_1" # VNet integration requires Developer or higher
      storage_account_replication = "LRS"
      enable_backups              = false
      log_retention_days          = 7
    }
    qa = {
      api_management_sku          = "Developer_1"
      storage_account_replication = "LRS"
      enable_backups              = true
      log_retention_days          = 30
    }
    prod = {
      api_management_sku          = "Developer_1" # Can be upgraded to Standard or Premium
      storage_account_replication = "GRS"
      enable_backups              = true
      log_retention_days          = 90
    }
  }
}

# Optional overrides for specific settings
variable "api_management_sku" {
  description = "SKU for API Management (overrides environment default if set)"
  type        = string
  default     = null
}


variable "storage_account_replication" {
  description = "Storage account replication type (overrides environment default if set)"
  type        = string
  default     = null
}

variable "subscription_id" {
  description = "Azure subscription ID"
  type        = string
  sensitive   = true
  default     = null
}

variable "client_id" {
  description = "Azure Service Principal client ID"
  type        = string
  sensitive   = true
  default     = null
}

variable "client_secret" {
  description = "Azure Service Principal client secret"
  type        = string
  sensitive   = true
  default     = null
}

variable "tenant_id" {
  description = "Azure tenant ID"
  type        = string
  sensitive   = true
  default     = null
}

variable "tags" {
  description = "Common tags for all resources"
  type        = map(string)
  default = {
    Project   = "Healthcare Application"
    ManagedBy = "Terraform"
  }
}

# VPN Gateway configuration
variable "vpn_client_address_space" {
  description = "Address space for VPN clients (point-to-site)"
  type        = list(string)
  default     = ["192.168.0.0/24"]
}

variable "enable_point_to_site_vpn" {
  description = "Enable point-to-site VPN for client connections"
  type        = bool
  default     = false
}

variable "vpn_root_certificate" {
  description = "Root certificate data for point-to-site VPN authentication"
  type        = string
  default     = null
  sensitive   = true
}
