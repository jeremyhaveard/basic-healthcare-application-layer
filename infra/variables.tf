# Variables for Healthcare Application Infrastructure

variable "location" {
  description = "The Azure region where resources will be created"
  type        = string
  default     = "East US"
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "project_name" {
  description = "Name of the project"
  type        = string
  default     = "healthcare"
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

variable "api_management_sku" {
  description = "SKU for API Management"
  type        = string
  default     = "Developer_1"
}

variable "function_app_sku" {
  description = "SKU for Function App Service Plan"
  type        = string
  default     = "Y1"
}

variable "storage_account_replication" {
  description = "Storage account replication type"
  type        = string
  default     = "LRS"
}

variable "tags" {
  description = "Common tags for all resources"
  type        = map(string)
  default = {
    Project     = "Healthcare Application"
    Environment = "dev"
    ManagedBy   = "Terraform"
  }
}
