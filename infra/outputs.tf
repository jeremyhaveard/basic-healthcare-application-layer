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

# Networking outputs
output "virtual_network_name" {
  description = "Name of the virtual network"
  value       = azurerm_virtual_network.healthcare_vnet.name
}

output "compute_subnet_id" {
  description = "ID of the compute subnet"
  value       = azurerm_subnet.compute_subnet.id
}

output "storage_subnet_id" {
  description = "ID of the storage subnet"
  value       = azurerm_subnet.storage_subnet.id
}

output "vpn_gateway_name" {
  description = "Name of the VPN gateway"
  value       = azurerm_virtual_network_gateway.healthcare_vpn.name
}

output "vpn_gateway_public_ip" {
  description = "Public IP address of the VPN gateway"
  value       = azurerm_public_ip.vpn_gateway_pip.ip_address
}

# Network Security Group outputs
output "compute_nsg_id" {
  description = "ID of the compute subnet network security group"
  value       = azurerm_network_security_group.compute_nsg.id
}

output "storage_nsg_id" {
  description = "ID of the storage subnet network security group"
  value       = azurerm_network_security_group.storage_nsg.id
}