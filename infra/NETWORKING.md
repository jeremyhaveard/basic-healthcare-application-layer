# Healthcare Application Network Architecture

## Overview

This infrastructure implements a secure network architecture with API Management in external mode and VPN connectivity for the healthcare application.

## Network Components

### Virtual Network (VNet)
- **Address Space**: `10.0.0.0/16`
- **Region**: East US (configurable)
- **Purpose**: Isolated network environment for healthcare infrastructure

### Subnets

#### 1. Compute Subnet (`10.0.1.0/24`)
- **Purpose**: Hosts API Management and future compute resources
- **Service Endpoints**: Microsoft.Storage, Microsoft.KeyVault, Microsoft.Sql
- **Security**: Network Security Group with API Management rules

#### 2. Storage Subnet (`10.0.2.0/24`)
- **Purpose**: Dedicated subnet for storage and data services
- **Service Endpoints**: Microsoft.Storage, Microsoft.KeyVault
- **Security**: Restricted NSG allowing only compute subnet access

#### 3. Gateway Subnet (`10.0.255.0/27`)
- **Purpose**: Required subnet for VPN Gateway
- **Name**: Must be exactly "GatewaySubnet"
- **Size**: /27 minimum for VPN Gateway

### API Management Configuration

#### External Mode
- **Access**: Public internet access with VNet backend integration
- **Benefits**: 
  - Public API endpoints for external consumers
  - Secure backend communication within VNet
  - Network isolation for backend services
- **Subnet**: Deployed in compute subnet
- **SKU**: Developer_1+ (required for VNet integration)

### VPN Gateway

#### Configuration
- **Type**: Route-based VPN
- **SKU**: VpnGw1 (production) / Basic (development)
- **Purpose**: Secure site-to-site and point-to-site connectivity

#### Point-to-Site VPN (Optional)
- **Client Address Space**: `192.168.0.0/24`
- **Protocols**: SSTP, IkeV2
- **Authentication**: Certificate-based
- **Configuration**: Controlled by `enable_point_to_site_vpn` variable

### Network Security

#### Compute Subnet NSG Rules
1. **HTTPS Inbound** (Priority 1000): Allow port 443 from any source
2. **HTTP Inbound** (Priority 1010): Allow port 80 for health checks
3. **APIM Management** (Priority 1020): Allow port 3443 from ApiManagement service tag

#### Storage Subnet NSG Rules
1. **Storage Access** (Priority 1000): Allow HTTPS from compute subnet
2. **Deny All** (Priority 4000): Block all other inbound traffic

### Storage Account Integration

#### Network Rules
- **Default Action**: Deny (security by default)
- **Bypass**: Azure Services
- **Allowed Subnets**: Compute and Storage subnets
- **Access**: Service endpoint based

## Security Benefits

1. **Network Isolation**: Separate subnets for different workloads
2. **Service Endpoints**: Direct, secure access to Azure services
3. **NSG Protection**: Layer 4 firewall rules
4. **Storage Security**: Network-level access controls
5. **VPN Connectivity**: Secure remote access

## Deployment Considerations

### Prerequisites
- API Management SKU must be Developer_1 or higher for VNet integration
- VPN Gateway deployment takes 30-45 minutes
- Storage account network rules may require temporary public access during initial setup

### Cost Implications
- VPN Gateway: ~$140-280/month depending on SKU
- API Management VNet integration: Included in Developer+ SKUs
- Network Security Groups: No additional cost
- Service Endpoints: No additional cost

### Scaling Options
- **VPN Gateway**: Can upgrade SKU for higher throughput
- **API Management**: Can scale to Standard/Premium for production
- **Subnets**: Can add additional subnets as needed

## Configuration Variables

### Network Settings
```hcl
vnet_address_space = ["10.0.0.0/16"]
compute_subnet_prefix = "10.0.1.0/24"
storage_subnet_prefix = "10.0.2.0/24"
gateway_subnet_prefix = "10.0.255.0/27"
```

### Point-to-Site VPN
```hcl
enable_point_to_site_vpn = true
vpn_client_address_space = ["192.168.0.0/24"]
vpn_root_certificate = "base64-encoded-certificate-data"
```

## Monitoring and Maintenance

### Recommended Monitoring
1. VPN Gateway connection status
2. API Management metrics
3. NSG flow logs
4. Storage account access logs

### Regular Maintenance
1. Certificate renewal for P2S VPN
2. NSG rule review
3. Storage access pattern analysis
4. API Management policy updates

## Future Enhancements

### Potential Additions
1. **Azure Firewall**: Centralized network security
2. **Private Endpoints**: Enhanced storage security
3. **Application Gateway**: Layer 7 load balancing
4. **ExpressRoute**: Dedicated connectivity
5. **Azure Bastion**: Secure VM access

### Compliance Considerations
- HIPAA compliance supported through network isolation
- Data encryption in transit via HTTPS/VPN
- Access logging and monitoring capabilities
- Network segmentation for compliance boundaries
