# Healthcare Application Infrastructure Layer

This repository contains the complete infrastructure for the Healthcare Application, including Azure resources for API management, secure storage, networking, and VPN connectivity.

## 🏗️ Architecture Overview

This infrastructure layer provides a secure, HIPAA-compliant environment with:

- **🚪 API Management**: External mode with VNet integration for secure API gateway
- **📦 Storage Account**: Private blob storage with network restrictions and GRS replication
- **🌐 Virtual Network**: Segmented subnets with proper security controls
- **🔐 VPN Gateway**: Site-to-site connectivity for on-premises integration
- **🛡️ Network Security**: NSGs, service endpoints, and defense-in-depth security

## 📊 Cost Summary

**Monthly Total: $736.15**

| Resource | Cost | Percentage |
|----------|------|------------|
| API Management (Developer_1) | $547.50 | 74% |
| VPN Gateway (VpnGw1) | $165.00 | 22% |
| Storage Account (GRS) | $20.00 | 3% |
| Public IP (Static) | $3.65 | 1% |

## 🌐 Network Architecture

### Virtual Network: `healthcare-vnet` (10.0.0.0/16)

#### Subnets:
- **Compute Subnet** (`10.0.1.0/24`): API Management and compute resources
- **Storage Subnet** (`10.0.2.0/24`): Storage services with service endpoints
- **GatewaySubnet** (`10.0.255.0/27`): VPN Gateway for site-to-site connectivity

#### Security Features:
- **Network Security Groups**: Layer 4 firewall protection
- **Service Endpoints**: Private access to Azure services
- **Storage Network Rules**: Deny all + VNet exception
- **TLS 1.2**: Required for all connections

## 🗃️ Resources Created

### Production Environment (Active)
- **Resource Group**: `healthcare-content-rg`
- **API Management**: `healthcare-api-36c5b57b` (External VNet mode)
- **Storage Account**: `healthcarestorefv0vlbg2` (Standard GRS)
- **VPN Gateway**: `healthcare-vpn-gateway` (VpnGw1 SKU)
- **Virtual Network**: `healthcare-vnet` with 3 subnets
- **Container**: `healthcare-files` (private access)

## 🚀 Deployment

### Automatic Deployment
Infrastructure is automatically deployed via GitHub Actions when changes are pushed to the `main` branch.

### Manual Deployment
```bash
cd infra
terraform init
terraform plan
terraform apply
```

### Environment Outputs
- `resource_group_name`: Name of the created resource group
- `storage_account_name`: Name of the storage account  
- `storage_container_name`: Name of the storage container
- `api_management_name`: Name of the API Management instance
- `api_management_gateway_url`: Gateway URL for the API Management

## 📈 Infrastructure Diagrams

Visual representations of the infrastructure are available in the `infra/diagrams/` folder:

- **`cost-estimate.mmd`**: Monthly cost breakdown pie chart
- **`architecture-detailed.mmd`**: Complete network topology with security details

To view diagrams in VS Code:
1. Install the Mermaid Chart extension
2. Open the `.mmd` files
3. Use `Ctrl+Shift+P` → "Mermaid Chart: Preview Diagram"

## 🔒 Security & Compliance

### HIPAA Compliance Features:
- **Encryption at Rest**: All storage encrypted with Microsoft-managed keys
- **Encryption in Transit**: TLS 1.2 required for all connections
- **Network Isolation**: Private VNet with controlled access
- **Access Control**: Service endpoints and network rules
- **Audit Logging**: Azure Monitor and diagnostic settings enabled

### Network Security:
- **API Management**: External mode allows public API access with secure backend
- **Storage Access**: Restricted to VNet only via service endpoints
- **VPN Connectivity**: Secure site-to-site connection for administrative access
- **NSG Rules**: Granular traffic control at subnet level

## 🔧 Multi-Environment Support

The infrastructure supports multiple environments with environment-specific configurations:

- **Production**: Current active deployment with full features
- **QA**: Ready to deploy with reduced scale and LRS storage
- **Development**: Consumption-tier API Management for cost optimization

## 📁 Repository Structure

```
├── README.md                   # This file - complete project overview
├── infra/                     # Terraform infrastructure code
│   ├── *.tf                  # Terraform configuration files
│   └── diagrams/             # Infrastructure diagrams
│       ├── cost-estimate.mmd
│       └── architecture-detailed.mmd
├── function_app/             # Azure Functions application code
├── web-ui/                   # Web interface
└── requirements.txt          # Python dependencies
```

## 🏥 Application Code

Application code and functions are managed within this repository for healthcare-specific functionality while maintaining proper separation between infrastructure and application layers.

## Security

- All storage containers are private
- HTTPS-only traffic enforced
- TLS 1.2 minimum
- Environment-specific security configurations
