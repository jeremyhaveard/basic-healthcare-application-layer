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
  use_cli         = false
  use_msi         = false
  subscription_id = var.subscription_id
  client_id       = var.client_id
  client_secret   = var.client_secret
  tenant_id       = var.tenant_id
}

# Local values for environment-specific configuration
locals {
  env_config  = var.environment_configs[var.environment]
  name_prefix = "${var.project_name}-${var.environment}"

  # Use override values if provided, otherwise use environment defaults
  api_management_sku          = coalesce(var.api_management_sku, local.env_config.api_management_sku)
  storage_account_replication = coalesce(var.storage_account_replication, local.env_config.storage_account_replication)

  # Network configuration
  vnet_address_space    = ["10.0.0.0/16"]
  compute_subnet_prefix = "10.0.1.0/24"
  storage_subnet_prefix = "10.0.2.0/24"
  gateway_subnet_prefix = "10.0.255.0/27" # Special subnet for VPN Gateway

  common_tags = merge(var.tags, {
    Environment = var.environment
    Project     = var.project_name
  })
}

# Environment-specific random IDs (maintains existing for prod)
resource "random_id" "suffix" {
  byte_length = 6
  keepers = var.environment == "prod" ? {
    environment    = "prod" # Fixed: was incorrectly set to "dev"
    resource_group = "healthcare-content-rg"
    } : {
    environment    = var.environment
    resource_group = "${local.name_prefix}-rg"
  }
}

resource "random_id" "apim_suffix" {
  byte_length = 4
  keepers = var.environment == "prod" ? {
    environment    = "prod" # Fixed: was incorrectly set to "dev"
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

# Virtual Network for healthcare infrastructure
resource "azurerm_virtual_network" "healthcare_vnet" {
  name                = var.environment == "prod" ? "healthcare-vnet" : "${local.name_prefix}-vnet-${random_id.suffix.hex}"
  address_space       = local.vnet_address_space
  location            = azurerm_resource_group.healthcare_rg.location
  resource_group_name = azurerm_resource_group.healthcare_rg.name

  tags = local.common_tags
}

# Compute Subnet - for future compute resources
resource "azurerm_subnet" "compute_subnet" {
  name                 = "compute-subnet"
  resource_group_name  = azurerm_resource_group.healthcare_rg.name
  virtual_network_name = azurerm_virtual_network.healthcare_vnet.name
  address_prefixes     = [local.compute_subnet_prefix]

  # Enable service endpoints for secure access to Azure services
  service_endpoints = [
    "Microsoft.Storage",
    "Microsoft.KeyVault",
    "Microsoft.Sql"
  ]
}

# Network Security Group for compute subnet
resource "azurerm_network_security_group" "compute_nsg" {
  name                = var.environment == "prod" ? "healthcare-compute-nsg" : "${local.name_prefix}-compute-nsg-${random_id.suffix.hex}"
  location            = azurerm_resource_group.healthcare_rg.location
  resource_group_name = azurerm_resource_group.healthcare_rg.name

  # Allow HTTPS inbound for API Management
  security_rule {
    name                       = "Allow-HTTPS-Inbound"
    priority                   = 1000
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  # Allow HTTP inbound for API Management (for health checks)
  security_rule {
    name                       = "Allow-HTTP-Inbound"
    priority                   = 1010
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  # Allow API Management management endpoint
  security_rule {
    name                       = "Allow-APIM-Management"
    priority                   = 1020
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "3443"
    source_address_prefix      = "ApiManagement"
    destination_address_prefix = "*"
  }

  tags = local.common_tags
}

# Associate NSG with compute subnet
resource "azurerm_subnet_network_security_group_association" "compute_nsg_association" {
  subnet_id                 = azurerm_subnet.compute_subnet.id
  network_security_group_id = azurerm_network_security_group.compute_nsg.id
}

# Storage Subnet - for storage and data services
resource "azurerm_subnet" "storage_subnet" {
  name                 = "storage-subnet"
  resource_group_name  = azurerm_resource_group.healthcare_rg.name
  virtual_network_name = azurerm_virtual_network.healthcare_vnet.name
  address_prefixes     = [local.storage_subnet_prefix]

  # Enable service endpoints for secure access to Azure services
  service_endpoints = [
    "Microsoft.Storage",
    "Microsoft.KeyVault"
  ]
}

# Network Security Group for storage subnet
resource "azurerm_network_security_group" "storage_nsg" {
  name                = var.environment == "prod" ? "healthcare-storage-nsg" : "${local.name_prefix}-storage-nsg-${random_id.suffix.hex}"
  location            = azurerm_resource_group.healthcare_rg.location
  resource_group_name = azurerm_resource_group.healthcare_rg.name

  # Allow storage traffic from compute subnet
  security_rule {
    name                       = "Allow-Storage-From-Compute"
    priority                   = 1000
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = local.compute_subnet_prefix
    destination_address_prefix = "*"
  }

  # Deny all other inbound traffic
  security_rule {
    name                       = "Deny-All-Other-Inbound"
    priority                   = 4000
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  tags = local.common_tags
}

# Associate NSG with storage subnet
resource "azurerm_subnet_network_security_group_association" "storage_nsg_association" {
  subnet_id                 = azurerm_subnet.storage_subnet.id
  network_security_group_id = azurerm_network_security_group.storage_nsg.id
}

# Gateway Subnet - required for VPN Gateway
resource "azurerm_subnet" "gateway_subnet" {
  name                 = "GatewaySubnet" # Must be exactly "GatewaySubnet"
  resource_group_name  = azurerm_resource_group.healthcare_rg.name
  virtual_network_name = azurerm_virtual_network.healthcare_vnet.name
  address_prefixes     = [local.gateway_subnet_prefix]
}

# Public IP for VPN Gateway
resource "azurerm_public_ip" "vpn_gateway_pip" {
  name                = var.environment == "prod" ? "healthcare-vpn-gateway-pip" : "${local.name_prefix}-vpn-gateway-pip-${random_id.suffix.hex}"
  location            = azurerm_resource_group.healthcare_rg.location
  resource_group_name = azurerm_resource_group.healthcare_rg.name
  allocation_method   = "Static"
  sku                 = "Standard"

  tags = local.common_tags
}

# VPN Gateway
resource "azurerm_virtual_network_gateway" "healthcare_vpn" {
  name                = var.environment == "prod" ? "healthcare-vpn-gateway" : "${local.name_prefix}-vpn-gateway-${random_id.suffix.hex}"
  location            = azurerm_resource_group.healthcare_rg.location
  resource_group_name = azurerm_resource_group.healthcare_rg.name

  type     = "Vpn"
  vpn_type = "RouteBased"

  active_active = false
  enable_bgp    = false
  sku           = var.environment == "prod" ? "VpnGw1" : "Basic"
  generation    = var.environment == "prod" ? "Generation1" : null

  ip_configuration {
    name                          = "vnetGatewayConfig"
    public_ip_address_id          = azurerm_public_ip.vpn_gateway_pip.id
    private_ip_address_allocation = "Dynamic"
    subnet_id                     = azurerm_subnet.gateway_subnet.id
  }

  # Optional point-to-site VPN configuration
  dynamic "vpn_client_configuration" {
    for_each = var.enable_point_to_site_vpn ? [1] : []
    content {
      address_space        = var.vpn_client_address_space
      vpn_client_protocols = ["SSTP", "IkeV2"]

      dynamic "root_certificate" {
        for_each = var.vpn_root_certificate != null ? [1] : []
        content {
          name             = "Healthcare-Root-Cert"
          public_cert_data = var.vpn_root_certificate
        }
      }
    }
  }

  tags = local.common_tags
}

# Storage Account per environment
resource "azurerm_storage_account" "healthcare_storage" {
  name                     = var.environment == "prod" ? "healthcarestorefv0vlbg2" : "${var.project_name}${var.environment}${random_id.suffix.hex}"
  resource_group_name      = azurerm_resource_group.healthcare_rg.name
  location                 = azurerm_resource_group.healthcare_rg.location
  account_tier             = "Standard"
  account_replication_type = local.storage_account_replication

  # Enable advanced features for production
  https_traffic_only_enabled              = true
  min_tls_version                        = "TLS1_2"
  public_network_access_enabled          = true
  allow_nested_items_to_be_public        = true
  shared_access_key_enabled              = true

  # Temporarily disable network restrictions for initial deployment
  # This resolves 403 authorization errors during Terraform operations
  # network_rules {
  #   default_action = "Allow"
  #   bypass         = ["AzureServices"]
  #   virtual_network_subnet_ids = [
  #     azurerm_subnet.compute_subnet.id,
  #     azurerm_subnet.storage_subnet.id
  #   ]
  # }

  # Additional production features
  dynamic "blob_properties" {
    for_each = local.env_config.enable_backups ? [1] : []
    content {
      versioning_enabled            = true
      change_feed_enabled           = true
      change_feed_retention_in_days = local.env_config.log_retention_days
    }
  }

  tags = local.common_tags
}

# Storage Container per environment
# Temporarily commented out to resolve 403 authorization errors
# The container exists in Azure but Terraform cannot read it due to permissions
# Uncomment after resolving service principal permissions
# resource "azurerm_storage_container" "healthcare_container" {
#   name                  = "healthcare-files"
#   storage_account_name  = azurerm_storage_account.healthcare_storage.name
#   container_access_type = "private"
#
#   depends_on = [azurerm_storage_account.healthcare_storage]
#
#   # Allow recreation if there are permission issues
#   lifecycle {
#     create_before_destroy = true
#     ignore_changes = [
#       # Ignore changes to metadata that might cause conflicts
#       metadata
#     ]
#   }
# }

# Optional: Re-enable network restrictions after initial deployment
# Uncomment this resource after the first successful deployment
# resource "azurerm_storage_account_network_rules" "healthcare_storage_network_rules" {
#   storage_account_id = azurerm_storage_account.healthcare_storage.id
#   
#   default_action = "Deny"
#   bypass         = ["AzureServices"]
#   virtual_network_subnet_ids = [
#     azurerm_subnet.compute_subnet.id,
#     azurerm_subnet.storage_subnet.id
#   ]
#   
#   depends_on = [azurerm_storage_container.healthcare_container]
# }

# API Management per environment (External mode with VNet integration)
resource "azurerm_api_management" "healthcare_apim" {
  name                = var.environment == "prod" ? "healthcare-api-${random_id.apim_suffix.hex}" : "${local.name_prefix}-api-${random_id.apim_suffix.hex}"
  location            = azurerm_resource_group.healthcare_rg.location
  resource_group_name = azurerm_resource_group.healthcare_rg.name
  publisher_name      = "Healthcare Organization"
  publisher_email     = var.environment == "prod" ? "admin@healthcare.com" : "admin@healthcare-${var.environment}.local"

  sku_name = local.api_management_sku

  # External VNet integration - allows public access while securing backend
  virtual_network_type = "External"

  virtual_network_configuration {
    subnet_id = azurerm_subnet.compute_subnet.id
  }

  tags = local.common_tags
}
