# Healthcare Application Infrastructure Layer

This repository contains the core infrastructure for the Healthcare Application, including Azure resources for storage, API Management, and foundational services.

## Architecture

This infrastructure layer provides:

- **API Management**: Centralized API gateway for healthcare services
- **Storage Account**: Secure blob storage for healthcare data and files
- **Resource Management**: Organized Azure resource groups with proper tagging
- **Multi-Environment Support**: Ready for dev, qa, and production deployments

## Resources Created

- Azure Resource Group
- Azure Storage Account with private container
- Azure API Management instance
- Environment-specific configurations and naming

## Deployment

The infrastructure is automatically deployed via GitHub Actions when changes are pushed to the `main` branch.

### Manual Deployment

```bash
cd infra
terraform init
terraform plan
terraform apply
```

### Environment Outputs

After deployment, the following outputs are available:

- `resource_group_name`: Name of the created resource group
- `storage_account_name`: Name of the storage account
- `storage_container_name`: Name of the storage container
- `api_management_name`: Name of the API Management instance
- `api_management_gateway_url`: Gateway URL for the API Management

## Infrastructure Details

See [infra/README.md](infra/README.md) for detailed infrastructure configuration, environment setup, and deployment options.

## Application Code

Application code and functions will be managed in separate repositories for better separation of concerns and deployment flexibility.

## Security

- All storage containers are private
- HTTPS-only traffic enforced
- TLS 1.2 minimum
- Environment-specific security configurations
