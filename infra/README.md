# Healthcare Application Infrastructure

This Terraform configuration supports multiple environments (dev, qa, prod) with environment-specific configurations.

## Current Status
- **Production**: ✅ Active and deployed
- **QA**: 🚧 Ready to deploy (when needed)
- **Development**: 🚧 Ready to deploy (when needed)

## Environment Structure

### Production (Current)
- **Resource Group**: `healthcare-content-rg` (maintains existing name)
- **Function App**: `healthcare-file-api-[suffix]`
- **API Management**: `healthcare-api-[suffix]`
- **Storage**: `healthcarestorefv0vlbg2` (maintains existing name)
- **Replication**: GRS (Geo-redundant)
- **Scale Limit**: 200 instances
- **Backups**: Enabled (90 days retention)

### QA (Future)
- **Resource Group**: `healthcare-qa-rg-[suffix]`
- **Function App**: `healthcare-qa-func-[suffix]`
- **API Management**: `healthcare-qa-api-[suffix]`
- **Storage**: `healthcareqa[suffix]`
- **Replication**: LRS (Local redundant)
- **Scale Limit**: 50 instances
- **Backups**: Enabled (30 days retention)

### Development (Future)
- **Resource Group**: `healthcare-dev-rg-[suffix]`
- **Function App**: `healthcare-dev-func-[suffix]`
- **API Management**: `healthcare-dev-api-[suffix]` (Consumption tier)
- **Storage**: `healthcaredev[suffix]`
- **Replication**: LRS (Local redundant)
- **Scale Limit**: 10 instances
- **Backups**: Disabled

## Deployment

### Current Production Deployment
```bash
# Uses terraform.tfvars (production defaults)
terraform plan
terraform apply
```

### Future Environment Deployments

#### Deploy QA Environment
```bash
terraform plan -var-file="terraform.tfvars.qa"
terraform apply -var-file="terraform.tfvars.qa"
```

#### Deploy Development Environment  
```bash
terraform plan -var-file="terraform.tfvars.dev"
terraform apply -var-file="terraform.tfvars.dev"
```

#### Deploy with Environment Variable
```bash
export TF_VAR_environment=qa
terraform plan
terraform apply
```

## Environment Configuration

Each environment has predefined defaults in `variables.tf`:

| Setting | Dev | QA | Prod |
|---------|-----|-----|------|
| API Management SKU | Consumption_0 | Developer_1 | Developer_1 |
| Function App SKU | Y1 | Y1 | Y1 |
| Storage Replication | LRS | LRS | GRS |
| Scale Limit | 10 | 50 | 200 |
| Backups | Disabled | 30 days | 90 days |
| CORS | * | * | *.healthcare.com |
| Log Level | DEBUG | DEBUG | WARNING |

## File Structure

```
infra/
├── main.tf                    # Main infrastructure configuration
├── variables.tf               # Variable definitions with environment defaults
├── outputs.tf                 # Output definitions
├── backend.tf                 # Azure backend configuration
├── terraform.tfvars          # Production configuration (current)
├── terraform.tfvars.dev      # Development configuration (future)
├── terraform.tfvars.qa       # QA configuration (future)
└── README.md                  # This file
```

## GitHub Actions

The current workflow deploys production using `terraform.tfvars`. To add multiple environments:

1. Create environment-specific GitHub environments (dev, qa, prod)
2. Set environment-specific secrets
3. Modify workflow to use appropriate tfvars file per environment

## Adding New Environments

1. **Add to validation**: Update the validation rule in `variables.tf`
2. **Add configuration**: Add new environment to `environment_configs` map
3. **Create tfvars**: Create `terraform.tfvars.[env]` file
4. **Update workflow**: Add environment-specific deployment jobs

## Security Features

- **Production**: Enhanced security with restricted CORS, GRS storage, extensive backups
- **Non-Production**: Relaxed settings for development efficiency
- **All Environments**: HTTPS-only, TLS 1.2 minimum, private storage containers
