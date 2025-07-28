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
    function_app_sku           = string
    storage_account_replication = string
    function_app_scale_limit   = number
    enable_backups             = bool
    log_retention_days         = number
  }))
  
  default = {
    dev = {
      api_management_sku          = "Consumption_0"
      function_app_sku           = "Y1"
      storage_account_replication = "LRS"
      function_app_scale_limit   = 10
      enable_backups             = false
      log_retention_days         = 7
    }
    qa = {
      api_management_sku          = "Developer_1"
      function_app_sku           = "Y1"
      storage_account_replication = "LRS"
      function_app_scale_limit   = 50
      enable_backups             = true
      log_retention_days         = 30
    }
    prod = {
      api_management_sku          = "Developer_1"
      function_app_sku           = "Y1"
      storage_account_replication = "GRS"
      function_app_scale_limit   = 200
      enable_backups             = true
      log_retention_days         = 90
    }
  }
}

# Optional overrides for specific settings
variable "api_management_sku" {
  description = "SKU for API Management (overrides environment default if set)"
  type        = string
  default     = null
}

variable "function_app_sku" {
  description = "SKU for Function App Service Plan (overrides environment default if set)"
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
    Project     = "Healthcare Application"
    ManagedBy   = "Terraform"
  }
}
