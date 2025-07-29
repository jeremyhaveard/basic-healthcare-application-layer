# Healthcare Function App

Simple Azure Function App with a health check endpoint.

## Features

- **Health Check Endpoint**: `/api/health` - Returns "OK" with HTTP 200
- **Azure Functions v4**: Latest stable version
- **Python 3.11**: Latest supported Python version for Azure Functions
- **Minimal Configuration**: Simple, clean setup

## Local Development

1. Install Azure Functions Core Tools
2. Install dependencies: `pip install -r requirements.txt`
3. Run locally: `func start`

## Deployment

The function is automatically deployed via GitHub Actions when pushed to main branch.

## Endpoints

- `GET /api/health` - Health check (returns "OK")

## Architecture

- **Runtime**: Python 3.11
- **Extension Bundle**: Microsoft.Azure.Functions.ExtensionBundle v4
- **Auth Level**: Anonymous (for health check)
- **Timeout**: 5 minutes
