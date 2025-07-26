# Remote State Configuration
# This ensures Terraform state is stored in Azure and shared across deployments
# UPDATED: Using completely separate backend to avoid resource conflicts
# Backend resources are managed by GitHub Actions, application resources by Terraform

terraform {
  backend "azurerm" {
    resource_group_name  = "terraform-state-backend-rg"
    storage_account_name = "tfbackendstate2025"
    container_name       = "terraform-state"
    key                  = "healthcare-infrastructure.tfstate"
    # ARM environment variables will be used for authentication:
    # ARM_CLIENT_ID, ARM_CLIENT_SECRET, ARM_SUBSCRIPTION_ID, ARM_TENANT_ID
  }
}
