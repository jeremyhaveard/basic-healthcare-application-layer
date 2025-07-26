# Terraform Import Configuration
# This file defines how to import existing resources automatically
# These resources were created by the GitHub Actions backend setup
# Updated: Triggering fresh deployment after resource group cleanup
# Deploy timestamp: 2025-07-26 - Clean slate deployment
# State fix: Resource group manually deleted from Azure, need to refresh state

# Commented out for clean deployment - no existing resources to import
# Import existing resource group (created by GitHub Actions for backend)
# import {
#   to = azurerm_resource_group.healthcare_rg
#   id = "/subscriptions/82ba81d8-2ee1-4c98-87ce-dc378bef4592/resourceGroups/healthcare-content-rg"
# }

# Import existing storage account (created by GitHub Actions for backend)
# import {
#   to = azurerm_storage_account.healthcare_storage
#   id = "/subscriptions/82ba81d8-2ee1-4c98-87ce-dc378bef4592/resourceGroups/healthcare-content-rg/providers/Microsoft.Storage/storageAccounts/healthcarestorefv0vlbg2"
# }

# import {
#   to = azurerm_storage_container.healthcare_container
#   id = "https://healthcarestorefv0vlbg2.blob.core.windows.net/healthcare-files"
# }
