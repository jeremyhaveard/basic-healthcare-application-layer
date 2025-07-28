# trigger pipeline
output "function_app_resource_id" {
  description = "Resource ID of the Azure Function App"
  value       = azurerm_linux_function_app.healthcare_function.id
}

output "function_app_health_url" {
  description = "Health endpoint URL of the Function App"
  value       = "https://${azurerm_linux_function_app.healthcare_function.default_hostname}/api/health"
}

# Add operations manually to ensure Function App compatibility
resource "azurerm_api_management_api_operation" "health_operation" {
  operation_id        = "healthCheck"
  api_name            = azurerm_api_management_api.healthcare_api.name
  api_management_name = azurerm_api_management.healthcare_apim.name
  resource_group_name = azurerm_resource_group.healthcare_rg.name
  display_name        = "Health Check"
  method              = "GET"
  url_template        = "/health"
  description         = "Returns the health status of the API"

  response {
    status_code = 200
    description = "API is healthy"
    representation {
      content_type = "application/json"
    }
  }
}

resource "azurerm_api_management_api_operation" "upload_operation" {
  operation_id        = "uploadFile"
  api_name            = azurerm_api_management_api.healthcare_api.name
  api_management_name = azurerm_api_management.healthcare_apim.name
  resource_group_name = azurerm_resource_group.healthcare_rg.name
  display_name        = "Upload File"
  method              = "POST"
  url_template        = "/upload"
  description         = "Upload a healthcare file"

  request {
    representation {
      content_type = "multipart/form-data"
    }
  }

  response {
    status_code = 200
    description = "File uploaded successfully"
    representation {
      content_type = "application/json"
    }
  }
}

# API Management Backend for Function App
resource "azurerm_api_management_backend" "healthcare_backend" {
  name                = "healthcare-function-backend"
  resource_group_name = azurerm_resource_group.healthcare_rg.name
  api_management_name = azurerm_api_management.healthcare_apim.name
  protocol            = "http"
  url                 = "https://${azurerm_linux_function_app.healthcare_function.default_hostname}/api"
  description         = "Backend for Healthcare Function App - ${local.function_app_name}"
  resource_id         = azurerm_linux_function_app.healthcare_function.id
  depends_on = [azurerm_linux_function_app.healthcare_function]
}

# Health Check Operation Policy - Route to Function App
resource "azurerm_api_management_api_operation_policy" "health_backend_policy" {
  api_name            = azurerm_api_management_api.healthcare_api.name
  api_management_name = azurerm_api_management.healthcare_apim.name
  resource_group_name = azurerm_resource_group.healthcare_rg.name
  operation_id        = azurerm_api_management_api_operation.health_operation.operation_id

  xml_content = <<XML
<policies>
  <inbound>
    <base />
    <set-backend-service backend-id="${azurerm_api_management_backend.healthcare_backend.name}" />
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
    azurerm_api_management_api_operation.health_operation,
    azurerm_api_management_backend.healthcare_backend
  ]
}

# Upload Operation Policy - Route to Function App Backend
resource "azurerm_api_management_api_operation_policy" "upload_backend_policy" {
  api_name            = azurerm_api_management_api.healthcare_api.name
  api_management_name = azurerm_api_management.healthcare_apim.name
  resource_group_name = azurerm_resource_group.healthcare_rg.name
  operation_id        = azurerm_api_management_api_operation.upload_operation.operation_id

  xml_content = <<XML
<policies>
  <inbound>
    <base />
    <set-backend-service backend-id="${azurerm_api_management_backend.healthcare_backend.name}" />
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
    azurerm_api_management_api_operation.upload_operation,
    azurerm_api_management_backend.healthcare_backend
  ]
}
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

}

# Correct Function App resource block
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
    FUNCTIONS_WORKER_RUNTIME        = "python"
    AzureWebJobsFeatureFlags        = "EnableWorkerIndexing"
    AZURE_STORAGE_CONNECTION_STRING = azurerm_storage_account.healthcare_storage.primary_connection_string
    HEALTHCARE_CONTAINER_NAME       = azurerm_storage_container.healthcare_container.name
    FUNCTIONS_EXTENSION_VERSION     = "~4"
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

# API Management API definition - Function App Compatible
resource "azurerm_api_management_api" "healthcare_api" {
  name                  = "healthcare-file-api"
  resource_group_name   = azurerm_resource_group.healthcare_rg.name
  api_management_name   = azurerm_api_management.healthcare_apim.name
  revision              = "1"
  display_name          = "Healthcare File Upload API"
  path                  = "files"
  protocols             = ["https"]
  subscription_required = false
  service_url           = "https://${azurerm_linux_function_app.healthcare_function.default_hostname}/api"
  lifecycle {
    create_before_destroy = true
  }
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
  value       = var.function_app_name_override != "" ? "override" : "generated" # trigger pipeline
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

