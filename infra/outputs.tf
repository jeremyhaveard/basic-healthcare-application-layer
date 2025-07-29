# Outputs for Healthcare Application Infrastructure

output "resource_group_name" {
  description = "Name of the resource group"
  value       = azurerm_resource_group.healthcare_rg.name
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


