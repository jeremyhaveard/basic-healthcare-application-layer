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
  # Authentication will use ARM_* environment variables set by GitHub Actions
}

# Local values for environment-specific configuration
locals {
  env_config = var.environment_configs[var.environment]
  name_prefix = "${var.project_name}-${var.environment}"
  
  # Use override values if provided, otherwise use environment defaults
  api_management_sku          = coalesce(var.api_management_sku, local.env_config.api_management_sku)
  function_app_sku           = coalesce(var.function_app_sku, local.env_config.function_app_sku)
  storage_account_replication = coalesce(var.storage_account_replication, local.env_config.storage_account_replication)
  
  common_tags = merge(var.tags, {
    Environment = var.environment
    Project     = var.project_name
  })
}

# Environment-specific random IDs (maintains existing for prod)
resource "random_id" "function_suffix" {
  byte_length = 6
  keepers = var.environment == "prod" ? {
    environment    = "dev"  # Keep existing prod values to avoid recreation
    resource_group = "healthcare-content-rg"
  } : {
    environment    = var.environment
    resource_group = "${local.name_prefix}-rg"
  }
}

resource "random_id" "apim_suffix" {
  byte_length = 4
  keepers = var.environment == "prod" ? {
    environment    = "dev"  # Keep existing prod values to avoid recreation
    resource_group = "healthcare-content-rg"
  } : {
    environment    = var.environment
    resource_group = "${local.name_prefix}-rg"
  }
}

# Resource Group per environment
resource "azurerm_resource_group" "healthcare_rg" {
  name     = var.environment == "prod" ? "healthcare-content-rg" : "${local.name_prefix}-rg-${random_id.function_suffix.hex}"
  location = var.location
  tags     = local.common_tags
}

# Service Plan per environment
resource "azurerm_service_plan" "healthcare_plan" {
  name                = var.environment == "prod" ? "healthcare-function-plan-${random_id.function_suffix.hex}" : "${local.name_prefix}-plan-${random_id.function_suffix.hex}"
  resource_group_name = azurerm_resource_group.healthcare_rg.name
  location            = azurerm_resource_group.healthcare_rg.location
  os_type             = "Linux"
  sku_name            = local.function_app_sku
  tags                = local.common_tags
}

# Storage Account per environment
resource "azurerm_storage_account" "healthcare_storage" {
  name                     = var.environment == "prod" ? "healthcarestorefv0vlbg2" : "${var.project_name}${var.environment}${random_id.function_suffix.hex}"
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

# Function App per environment
resource "azurerm_linux_function_app" "healthcare_function" {
  name                = var.environment == "prod" ? "healthcare-file-api-${random_id.function_suffix.hex}" : "${local.name_prefix}-func-${random_id.function_suffix.hex}"
  resource_group_name = azurerm_resource_group.healthcare_rg.name
  location            = azurerm_resource_group.healthcare_rg.location

  storage_account_name       = azurerm_storage_account.healthcare_storage.name
  storage_account_access_key = azurerm_storage_account.healthcare_storage.primary_access_key
  service_plan_id            = azurerm_service_plan.healthcare_plan.id

  site_config {
    application_stack {
      python_version = "3.9"  # Changed from 3.11 for better consumption plan compatibility
    }
    cors {
      allowed_origins = var.environment == "prod" ? ["https://*.healthcare.com"] : ["*"]
    }
    app_scale_limit = local.env_config.function_app_scale_limit
  }

  app_settings = {
    "FUNCTIONS_EXTENSION_VERSION"     = "~4"  # Use v4 for Python 3.9 support
    "FUNCTIONS_WORKER_RUNTIME"        = "python"
    "WEBSITE_PYTHON_DEFAULT_VERSION"  = "3.9"  # Match python_version setting
    "AzureWebJobsFeatureFlags"        = "EnableWorkerIndexing"
    "AZURE_STORAGE_CONNECTION_STRING" = azurerm_storage_account.healthcare_storage.primary_connection_string
    "HEALTHCARE_CONTAINER_NAME"       = azurerm_storage_container.healthcare_container.name
    "ENVIRONMENT"                     = var.environment
    "LOG_LEVEL"                       = var.environment == "prod" ? "WARNING" : "DEBUG"
    "WEBSITE_RUN_FROM_PACKAGE"        = "1"  # Required for zip deployment
    "SCM_DO_BUILD_DURING_DEPLOYMENT"  = "false"  # Disable remote build for consumption
    "AZURE_FUNCTIONS_PYTHON_PROGRAMMING_MODEL" = "v2"  # v2 programming model for v4 runtime
    "FUNCTIONS_WORKER_PYTHON_VERSION" = "3.9"  # Explicit Python version for worker
  }

  depends_on = [
    azurerm_service_plan.healthcare_plan,
    azurerm_storage_account.healthcare_storage,
    azurerm_storage_container.healthcare_container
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
