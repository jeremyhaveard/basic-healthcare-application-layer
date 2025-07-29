#!/bin/bash

# Simple deployment test script
set -e

echo "🧪 Testing Function App Deployment Locally..."

FUNCTION_APP_NAME="healthcare-func-test"
RESOURCE_GROUP="healthcare-content-rg"

# Check if Function App exists
echo "🔍 Checking if Function App exists..."
if az functionapp show --name "$FUNCTION_APP_NAME" --resource-group "$RESOURCE_GROUP" >/dev/null 2>&1; then
    echo "✅ Function App found: $FUNCTION_APP_NAME"
    
    # Create deployment package
    echo "📦 Creating deployment package..."
    cd function_app
    zip -r ../function_app.zip . -x "*.pyc" "__pycache__/*" ".git/*" "*.zip"
    cd ..
    
    # Test deployment
    echo "🚀 Testing deployment..."
    az functionapp deployment source config-zip \
        --resource-group "$RESOURCE_GROUP" \
        --name "$FUNCTION_APP_NAME" \
        --src "function_app.zip"
    
    echo "✅ Deployment test completed!"
    
    # Clean up
    rm -f function_app.zip
    
else
    echo "❌ Function App not found. Please ensure Terraform has deployed the infrastructure."
    echo "💡 Run: cd infra && terraform apply"
fi
