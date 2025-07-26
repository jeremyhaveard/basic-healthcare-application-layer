# Terraform Import Configuration
# This file defines how to import existing resources automatically
# 
# CLEAN DEPLOYMENT - NO IMPORTS NEEDED
# All resources will be created fresh by Terraform
# GitHub Actions only handles the backend state storage
# 
# Fixed: Removed duplicate resource management between GitHub Actions and Terraform
# - GitHub Actions: Only manages backend state infrastructure 
# - Terraform: Manages ALL application resources (RG, storage, Function App, API Management)
#
# Deploy timestamp: 2025-07-26 - Duplicate resource conflict resolved

# All import blocks commented out for clean deployment
# No existing resources to import - Terraform creates everything

# Previously was importing:
# - azurerm_resource_group.healthcare_rg
# - azurerm_storage_account.healthcare_storage  
# - azurerm_storage_container.healthcare_container
#
# Now these are all created fresh by Terraform main.tf
