# Terraform configuration for Azure healthcare infrastructure

terraform {
  required_version = ">= 1.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.1"
    }
  }
}

provider "azurerm" {
  features {}
}

# Data source to get current Azure configuration
data "azurerm_client_config" "current" {}

# Variables for customization
variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "location" {
  description = "Azure region for resources"
  type        = string
  default     = "East US"
}

variable "resource_group_name" {
  description = "Name of the resource group"
  type        = string
  default     = "healthcare-content-rg"
}

variable "function_app_name_override" {
  description = "Override for Function App name (optional). If not provided, will use generated name."
  type        = string
  default     = ""
}

# Use existing Function App name if provided, otherwise generate new one
locals {
  function_app_name = var.function_app_name_override != "" ? var.function_app_name_override : "healthcare-file-api-${random_id.function_suffix.hex}"
  service_plan_name = var.function_app_name_override != "" ? "healthcare-function-plan-${substr(var.function_app_name_override, -12, -1)}" : "healthcare-function-plan-${random_id.function_suffix.hex}"
}

# Random suffixes for unique resource names
resource "random_id" "function_suffix" {
  byte_length = 6
  
  # Ensure stable naming across terraform runs
  keepers = {
    resource_group = var.resource_group_name
    environment    = var.environment
  }
}

resource "random_id" "apim_suffix" {
  byte_length = 4
  
  # Ensure stable naming across terraform runs
  keepers = {
    resource_group = var.resource_group_name
    environment    = var.environment
  }
}

# Create or use existing resource group
resource "azurerm_resource_group" "healthcare_rg" {
  name     = var.resource_group_name
  location = var.location

  tags = {
    Environment = var.environment
    Project     = "HealthcareApp"
    ManagedBy   = "Terraform"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedOn"],
      tags["LastModified"]
    ]
  }
}

# Create storage account if it doesn't exist
resource "azurerm_storage_account" "healthcare_storage" {
  name                     = "healthcarestorefv0vlbg2"
  resource_group_name      = azurerm_resource_group.healthcare_rg.name
  location                 = azurerm_resource_group.healthcare_rg.location
  account_tier             = "Standard"
  account_replication_type = "LRS"

  tags = {
    Environment = var.environment
    Project     = "HealthcareApp"
    ManagedBy   = "Terraform"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedOn"],
      tags["LastModified"]
    ]
  }
}

# Create storage container
resource "azurerm_storage_container" "healthcare_container" {
  name                  = "healthcare-files"
  storage_account_name  = azurerm_storage_account.healthcare_storage.name
  container_access_type = "private"
}

# Create new Azure Service Plan
resource "azurerm_service_plan" "healthcare_plan" {
  name                = local.service_plan_name
  resource_group_name = azurerm_resource_group.healthcare_rg.name
  location            = azurerm_resource_group.healthcare_rg.location
  os_type             = "Linux"
  sku_name            = "Y1"

  tags = {
    Environment = var.environment
    Project     = "HealthcareApp"
    ManagedBy   = "Terraform"
  }

  lifecycle {
    create_before_destroy = true
    ignore_changes = [
      tags["CreatedOn"],
      tags["LastModified"]
    ]
  }
}

# Create new Azure Function App
resource "azurerm_linux_function_app" "healthcare_function" {
  name                = local.function_app_name
  resource_group_name = azurerm_resource_group.healthcare_rg.name
  location            = azurerm_resource_group.healthcare_rg.location
  service_plan_id     = azurerm_service_plan.healthcare_plan.id

  storage_account_name       = azurerm_storage_account.healthcare_storage.name
  storage_account_access_key = azurerm_storage_account.healthcare_storage.primary_access_key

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

  tags = {
    Environment = var.environment
    Project     = "HealthcareApp"
    ManagedBy   = "Terraform"
  }

  lifecycle {
    create_before_destroy = true
    ignore_changes = [
      tags["CreatedOn"],
      tags["LastModified"],
      app_settings["WEBSITE_RUN_FROM_PACKAGE"]
    ]
  }
}

# Create new API Management
resource "azurerm_api_management" "healthcare_apim" {
  name                = "healthcare-api-${random_id.apim_suffix.hex}"
  location            = azurerm_resource_group.healthcare_rg.location
  resource_group_name = azurerm_resource_group.healthcare_rg.name
  publisher_name      = "Healthcare Organization"
  publisher_email     = "admin@healthcare.local"
  sku_name            = "Developer_1"

  tags = {
    Environment = var.environment
    Project     = "HealthcareApp"
    ManagedBy   = "Terraform"
  }

  lifecycle {
    create_before_destroy = true
    ignore_changes = [
      tags["CreatedOn"],
      tags["LastModified"]
    ]
  }
}

# API Management API definition
resource "azurerm_api_management_api" "healthcare_api" {
  name                  = "healthcare-file-api"
  resource_group_name   = azurerm_resource_group.healthcare_rg.name
  api_management_name   = azurerm_api_management.healthcare_apim.name
  revision              = "1"
  display_name          = "Healthcare File Upload API"
  path                  = "files"
  protocols             = ["https"]
  subscription_required = false

  import {
    content_format = "openapi+json"
    content_value = jsonencode({
      openapi = "3.0.0"
      info = {
        title   = "Healthcare File Upload API"
        version = "1.0.0"
      }
      paths = {
        "/health" = {
          get = {
            summary     = "Health check endpoint"
            operationId = "healthCheck"
            description = "Returns the health status of the API"
            responses = {
              "200" = {
                description = "API is healthy"
                content = {
                  "application/json" = {
                    schema = {
                      type = "object"
                      properties = {
                        status    = { type = "string" }
                        message   = { type = "string" }
                        timestamp = { type = "string" }
                        service   = { type = "string" }
                      }
                    }
                  }
                }
              }
              "500" = {
                description = "API is unhealthy"
              }
            }
          }
        }
        "/upload" = {
          post = {
            summary     = "Upload a healthcare file"
            operationId = "uploadFile"
            requestBody = {
              content = {
                "multipart/form-data" = {
                  schema = {
                    type = "object"
                    properties = {
                      file = {
                        type   = "string"
                        format = "binary"
                      }
                      fileName = {
                        type = "string"
                      }
                    }
                    required = ["file"]
                  }
                }
              }
            }
            responses = {
              "200" = {
                description = "File uploaded successfully"
                content = {
                  "application/json" = {
                    schema = {
                      type = "object"
                      properties = {
                        message  = { type = "string" }
                        fileName = { type = "string" }
                        fileUrl  = { type = "string" }
                      }
                    }
                  }
                }
              }
              "400" = {
                description = "Bad request"
              }
              "500" = {
                description = "Internal server error"
              }
            }
          }
        }
      }
    })
  }

  lifecycle {
    create_before_destroy = true
  }
}

# Function App Host Key for API Management Authentication
resource "azurerm_api_management_named_value" "function_key" {
  name                = "function-app-key"
  resource_group_name = azurerm_resource_group.healthcare_rg.name
  api_management_name = azurerm_api_management.healthcare_apim.name
  display_name        = "Function_App_Host_Key"
  value               = azurerm_linux_function_app.healthcare_function.site_credential[0].password
  secret              = true
}

# API Management Backend for Function App
resource "azurerm_api_management_backend" "healthcare_backend" {
  name                = "healthcare-function-backend"
  resource_group_name = azurerm_resource_group.healthcare_rg.name
  api_management_name = azurerm_api_management.healthcare_apim.name
  protocol            = "http"
  url                 = "https://${azurerm_linux_function_app.healthcare_function.default_hostname}/api"
  description         = "Backend for Healthcare Function App - ${local.function_app_name}"
  
  # Function App Resource ID for proper linking
  resource_id = "https://management.azure.com${azurerm_linux_function_app.healthcare_function.id}"

  lifecycle {
    create_before_destroy = true
    # This ensures the backend is recreated when Function App changes
    replace_triggered_by = [
      azurerm_linux_function_app.healthcare_function
    ]
  }
}

# Health Check Operation Policy - Mock Response (No Function App Dependency)
resource "azurerm_api_management_api_operation_policy" "health_mock_policy" {
  api_name            = azurerm_api_management_api.healthcare_api.name
  api_management_name = azurerm_api_management.healthcare_apim.name
  resource_group_name = azurerm_resource_group.healthcare_rg.name
  operation_id        = "healthCheck"

  xml_content = <<XML
<policies>
  <inbound>
    <base />
    <mock-response status-code="200" content-type="application/json">
      <set-body>{
        "status": "healthy",
        "message": "Healthcare API is running",
        "timestamp": "@(DateTime.UtcNow.ToString("yyyy-MM-ddTHH:mm:ssZ"))",
        "service": "Healthcare File API",
        "version": "1.0.0",
        "source": "API Management Mock"
      }</set-body>
    </mock-response>
  </inbound>
  <backend>
    <base />
  </backend>
  <outbound>
    <base />
  </outbound>
  <on-error>
    <base />
  </on-error>
</policies>
XML

  depends_on = [azurerm_api_management_api.healthcare_api]
}

# Upload Operation Policy - Route to Function App Backend
resource "azurerm_api_management_api_operation_policy" "upload_backend_policy" {
  api_name            = azurerm_api_management_api.healthcare_api.name
  api_management_name = azurerm_api_management.healthcare_apim.name
  resource_group_name = azurerm_resource_group.healthcare_rg.name
  operation_id        = "uploadFile"

  xml_content = <<XML
<policies>
  <inbound>
    <base />
    <!-- Set the backend service to the Function App -->
    <set-backend-service backend-id="healthcare-function-backend" />
    <!-- Add Function App authentication -->
    <set-header name="x-functions-key" exists-action="override">
      <value>{{function-app-key}}</value>
    </set-header>
  </inbound>
  <backend>
    <base />
  </backend>
  <outbound>
    <base />
  </outbound>
  <on-error>
    <base />
  </on-error>
</policies>
XML

  depends_on = [
    azurerm_api_management_api.healthcare_api,
    azurerm_api_management_backend.healthcare_backend,
    azurerm_api_management_named_value.function_key
  ]
}

# Outputs for GitHub Actions and reference
output "resource_group_name" {
  description = "Name of the resource group"
  value       = azurerm_resource_group.healthcare_rg.name
}

output "storage_account_name" {
  description = "Name of the storage account"
  value       = azurerm_storage_account.healthcare_storage.name
}

output "container_name" {
  description = "Name of the container"
  value       = azurerm_storage_container.healthcare_container.name
}

output "storage_account_id" {
  description = "ID of the storage account"
  value       = azurerm_storage_account.healthcare_storage.id
}

output "primary_blob_endpoint" {
  description = "Primary blob endpoint of the storage account"
  value       = azurerm_storage_account.healthcare_storage.primary_blob_endpoint
}

output "function_app_name" {
  description = "Name of the Azure Function App"
  value       = azurerm_linux_function_app.healthcare_function.name
}

output "function_app_actual_name" {
  description = "Actual Function App name being used (shows override vs generated)"
  value       = local.function_app_name
}

output "function_app_source" {
  description = "Source of Function App name (override or generated)"
  value       = var.function_app_name_override != "" ? "override" : "generated"
}

output "service_plan_name" {
  description = "Name of the Service Plan"
  value       = azurerm_service_plan.healthcare_plan.name
}

output "function_app_url" {
  description = "URL of the Azure Function App"
  value       = "https://${azurerm_linux_function_app.healthcare_function.default_hostname}"
}

output "api_management_name" {
  description = "Name of the API Management instance"
  value       = azurerm_api_management.healthcare_apim.name
}

output "api_management_gateway_url" {
  description = "Gateway URL of the API Management instance"
  value       = azurerm_api_management.healthcare_apim.gateway_url
}

output "file_upload_api_url" {
  description = "Complete URL for the file upload API"
  value       = "${azurerm_api_management.healthcare_apim.gateway_url}/files/upload"
}

output "health_check_api_url" {
  description = "Complete URL for the health check API"
  value       = "${azurerm_api_management.healthcare_apim.gateway_url}/files/health"
}

output "health_check_direct_url" {
  description = "Direct URL for the health check (bypassing API Management)"
  value       = "https://${azurerm_linux_function_app.healthcare_function.default_hostname}/api/health"
}
