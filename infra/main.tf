# Healthcare Application Infrastructure
# Multi-environment setup: currently prod only, ready for dev/qa expansion
# API configuration will be done manually in Azure Portal

terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~>3.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~>3.0"
    }
  }
}

provider "azurerm" {
  features {}
  # Use Service Principal authentication with environment variables
  # These will be set by GitHub Actions using the AZURE_CREDENTIALS secret
  use_cli                = false
  use_msi                = false
  subscription_id        = var.subscription_id
  client_id              = var.client_id
  client_secret          = var.client_secret
  tenant_id              = var.tenant_id
}

# Local values for environment-specific configuration
locals {
  env_config = var.environment_configs[var.environment]
  name_prefix = "${var.project_name}-${var.environment}"
  
  # Use override values if provided, otherwise use environment defaults
  api_management_sku          = coalesce(var.api_management_sku, local.env_config.api_management_sku)
  storage_account_replication = coalesce(var.storage_account_replication, local.env_config.storage_account_replication)
  
  common_tags = merge(var.tags, {
    Environment = var.environment
    Project     = var.project_name
  })
}

# Environment-specific random IDs (maintains existing for prod)
resource "random_id" "suffix" {
  byte_length = 6
  keepers = var.environment == "prod" ? {
    environment    = "prod"  # Fixed: was incorrectly set to "dev"
    resource_group = "healthcare-content-rg"
  } : {
    environment    = var.environment
    resource_group = "${local.name_prefix}-rg"
  }
}

resource "random_id" "apim_suffix" {
  byte_length = 4
  keepers = var.environment == "prod" ? {
    environment    = "prod"  # Fixed: was incorrectly set to "dev"
    resource_group = "healthcare-content-rg"
  } : {
    environment    = var.environment
    resource_group = "${local.name_prefix}-rg"
  }
}

# Resource Group per environment
resource "azurerm_resource_group" "healthcare_rg" {
  name     = var.environment == "prod" ? "healthcare-content-rg" : "${local.name_prefix}-rg-${random_id.suffix.hex}"
  location = var.location
  tags     = local.common_tags
}

# Storage Account per environment
resource "azurerm_storage_account" "healthcare_storage" {
  name                     = var.environment == "prod" ? "healthcarestorefv0vlbg2" : "${var.project_name}${var.environment}${random_id.suffix.hex}"
  resource_group_name      = azurerm_resource_group.healthcare_rg.name
  location                 = azurerm_resource_group.healthcare_rg.location
  account_tier             = "Standard"
  account_replication_type = local.storage_account_replication
  
  # Enable advanced features for production
  https_traffic_only_enabled = true
  min_tls_version          = "TLS1_2"
  
  # Additional production features
  dynamic "blob_properties" {
    for_each = local.env_config.enable_backups ? [1] : []
    content {
      versioning_enabled = true
      change_feed_enabled = true
      change_feed_retention_in_days = local.env_config.log_retention_days
    }
  }
  
  tags = local.common_tags
}

# Storage Container per environment
resource "azurerm_storage_container" "healthcare_container" {
  name                  = "healthcare-files"
  storage_account_name  = azurerm_storage_account.healthcare_storage.name
  container_access_type = "private"
}

# Service Plan for Function App
resource "azurerm_service_plan" "healthcare_plan" {
  name                = var.environment == "prod" ? "healthcare-plan-${random_id.suffix.hex}" : "${local.name_prefix}-plan-${random_id.suffix.hex}"
  resource_group_name = azurerm_resource_group.healthcare_rg.name
  location            = azurerm_resource_group.healthcare_rg.location
  os_type             = "Linux"
  sku_name            = "Y1"  # Consumption plan
  tags                = local.common_tags
}

# Function App with minimal settings
resource "azurerm_linux_function_app" "healthcare_function" {
  name                = var.environment == "prod" ? "healthcare-func-${random_id.suffix.hex}" : "${local.name_prefix}-func-${random_id.suffix.hex}"
  resource_group_name = azurerm_resource_group.healthcare_rg.name
  location            = azurerm_resource_group.healthcare_rg.location
  service_plan_id     = azurerm_service_plan.healthcare_plan.id

  storage_account_name       = azurerm_storage_account.healthcare_storage.name
  storage_account_access_key = azurerm_storage_account.healthcare_storage.primary_access_key

  site_config {
    application_stack {
      python_version = "3.11"  # Latest stable Python version for Azure Functions
    }
    
    # Enable CORS for testing
    cors {
      allowed_origins = ["*"]
    }
    
    # Ensure proper initialization
    use_32_bit_worker        = false
    always_on                = false  # Not available for consumption plan
    ftps_state              = "Disabled"
  }

  # Minimal app settings for Azure Functions v4
  app_settings = {
    "FUNCTIONS_EXTENSION_VERSION"                = "~4"
    "FUNCTIONS_WORKER_RUNTIME"                   = "python"
    "AzureWebJobsStorage"                        = azurerm_storage_account.healthcare_storage.primary_connection_string
    "WEBSITE_CONTENTAZUREFILECONNECTIONSTRING"  = azurerm_storage_account.healthcare_storage.primary_connection_string
    "WEBSITE_CONTENTSHARE"                       = "healthcare-func-content"
    "APPINSIGHTS_INSTRUMENTATIONKEY"             = ""  # Optional: add Application Insights later
  }

  # Ensure Function App is created after storage
  depends_on = [
    azurerm_storage_account.healthcare_storage,
    azurerm_service_plan.healthcare_plan
  ]

  tags = local.common_tags
}


# API Management per environment
resource "azurerm_api_management" "healthcare_apim" {
  name                = var.environment == "prod" ? "healthcare-api-${random_id.apim_suffix.hex}" : "${local.name_prefix}-api-${random_id.apim_suffix.hex}"
  location            = azurerm_resource_group.healthcare_rg.location
  resource_group_name = azurerm_resource_group.healthcare_rg.name
  publisher_name      = "Healthcare Organization"
  publisher_email     = var.environment == "prod" ? "admin@healthcare.com" : "admin@healthcare-${var.environment}.local"

  sku_name = local.api_management_sku

  tags = local.common_tags
}
