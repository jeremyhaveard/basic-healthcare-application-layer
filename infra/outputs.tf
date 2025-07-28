# Outputs for Healthcare Application Infrastructure

output "resource_group_name" {
  description = "Name of the resource group"
  value       = azurerm_resource_group.healthcare_rg.name
}

output "function_app_name" {
  description = "Name of the Function App"
  value       = azurerm_linux_function_app.healthcare_function.name
}

output "function_app_url" {
  description = "URL of the Function App"
  value       = "https://${azurerm_linux_function_app.healthcare_function.name}.azurewebsites.net"
}

output "api_management_name" {
  description = "Name of the API Management instance"
  value       = azurerm_api_management.healthcare_apim.name
}

output "api_management_gateway_url" {
  description = "Gateway URL of the API Management instance"
  value       = azurerm_api_management.healthcare_apim.gateway_url
}

output "storage_account_name" {
  description = "Name of the storage account"
  value       = azurerm_storage_account.healthcare_storage.name
}

output "storage_container_name" {
  description = "Name of the storage container"
  value       = azurerm_storage_container.healthcare_container.name
}

output "health_endpoint" {
  description = "Health check endpoint URL"
  value       = "https://${azurerm_linux_function_app.healthcare_function.name}.azurewebsites.net/api/health"
}

output "upload_endpoint" {
  description = "Upload endpoint URL"
  value       = "https://${azurerm_linux_function_app.healthcare_function.name}.azurewebsites.net/api/upload"
}
