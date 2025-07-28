# Healthcare Application Infrastructure
# Simplified to only include API Management instance and Function App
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

# Use existing random IDs to maintain current resource names
resource "random_id" "function_suffix" {
  byte_length = 6
  keepers = {
    environment    = "dev"
    resource_group = "healthcare-content-rg"
  }
}

resource "random_id" "apim_suffix" {
  byte_length = 4
  keepers = {
    environment    = "dev"
    resource_group = "healthcare-content-rg"
  }
}

# Use existing resource group
resource "azurerm_resource_group" "healthcare_rg" {
  name     = "healthcare-content-rg"
  location = "East US"
  tags = {
    Environment = "dev"
    ManagedBy   = "Terraform"
    Project     = "HealthcareApp"
  }
}

# Use existing service plan
resource "azurerm_service_plan" "healthcare_plan" {
  name                = "healthcare-function-plan-${random_id.function_suffix.hex}"
  resource_group_name = azurerm_resource_group.healthcare_rg.name
  location            = azurerm_resource_group.healthcare_rg.location
  os_type             = "Linux"
  sku_name            = "Y1"
  tags = {
    Environment = "dev"
    ManagedBy   = "Terraform"
    Project     = "HealthcareApp"
  }
}

# Use existing storage account
resource "azurerm_storage_account" "healthcare_storage" {
  name                     = "healthcarestorefv0vlbg2"
  resource_group_name      = azurerm_resource_group.healthcare_rg.name
  location                 = azurerm_resource_group.healthcare_rg.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  tags = {
    Environment = "dev"
    ManagedBy   = "Terraform"
    Project     = "HealthcareApp"
  }
}

# Use existing storage container
resource "azurerm_storage_container" "healthcare_container" {
  name                  = "healthcare-files"
  storage_account_name  = azurerm_storage_account.healthcare_storage.name
  container_access_type = "private"
}

# Use existing Function App
resource "azurerm_linux_function_app" "healthcare_function" {
  name                = "healthcare-file-api-${random_id.function_suffix.hex}"
  resource_group_name = azurerm_resource_group.healthcare_rg.name
  location            = azurerm_resource_group.healthcare_rg.location

  storage_account_name       = azurerm_storage_account.healthcare_storage.name
  storage_account_access_key = azurerm_storage_account.healthcare_storage.primary_access_key
  service_plan_id            = azurerm_service_plan.healthcare_plan.id

  site_config {
    application_stack {
      python_version = "3.11"
    }
    cors {
      allowed_origins = ["*"]
    }
  }

  app_settings = {
    "FUNCTIONS_WORKER_RUNTIME"        = "python"
    "AzureWebJobsFeatureFlags"        = "EnableWorkerIndexing"
    "AZURE_STORAGE_CONNECTION_STRING" = azurerm_storage_account.healthcare_storage.primary_connection_string
    "HEALTHCARE_CONTAINER_NAME"       = azurerm_storage_container.healthcare_container.name
  }

  depends_on = [
    azurerm_service_plan.healthcare_plan,
    azurerm_storage_account.healthcare_storage,
    azurerm_storage_container.healthcare_container
  ]

  tags = {
    Environment = "dev"
    ManagedBy   = "Terraform"
    Project     = "HealthcareApp"
  }
}

# Use existing API Management (simplified - no APIs, just the instance)
resource "azurerm_api_management" "healthcare_apim" {
  name                = "healthcare-api-${random_id.apim_suffix.hex}"
  location            = azurerm_resource_group.healthcare_rg.location
  resource_group_name = azurerm_resource_group.healthcare_rg.name
  publisher_name      = "Healthcare Organization"
  publisher_email     = "admin@healthcare.local"

  sku_name = "Developer_1"

  tags = {
    Environment = "dev"
    ManagedBy   = "Terraform"
    Project     = "HealthcareApp"
  }
}
