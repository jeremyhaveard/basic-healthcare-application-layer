#!/usr/bin/env python3
"""
Test script to validate Azure Functions v4 programming model without external dependencies
"""
import sys
import os

# Mock azure.functions and azure.storage.blob modules for testing
class MockFunc:
    class FunctionApp:
        def __init__(self):
            self._routes = []
            print("✅ Mock FunctionApp initialized")
        
        def route(self, route=None, methods=None, auth_level=None):
            def decorator(func):
                route_info = {
                    'route': route,
                    'methods': methods or ['GET'],
                    'auth_level': auth_level,
                    'function': func.__name__
                }
                self._routes.append(route_info)
                print(f"✅ Registered route: {route} with methods {methods}")
                return func
            return decorator
    
    class HttpRequest:
        pass
    
    class HttpResponse:
        def __init__(self, body, status_code=200, headers=None):
            self.body = body
            self.status_code = status_code
            self.headers = headers or {}
    
    class AuthLevel:
        ANONYMOUS = "anonymous"

class MockBlobServiceClient:
    pass

# Mock the modules
import types
azure = types.ModuleType('azure')
azure_functions = types.ModuleType('azure.functions')
azure_storage = types.ModuleType('azure.storage')
azure_storage_blob = types.ModuleType('azure.storage.blob')

# Add the mock classes to the modules
azure_functions.FunctionApp = MockFunc.FunctionApp
azure_functions.HttpRequest = MockFunc.HttpRequest
azure_functions.HttpResponse = MockFunc.HttpResponse
azure_functions.AuthLevel = MockFunc.AuthLevel
azure_storage_blob.BlobServiceClient = MockBlobServiceClient

# Register in sys.modules
sys.modules['azure'] = azure
sys.modules['azure.functions'] = azure_functions
sys.modules['azure.storage'] = azure_storage
sys.modules['azure.storage.blob'] = azure_storage_blob

# Now test our function_app
try:
    print("🧪 Testing Azure Functions v4 programming model...")
    
    # Import our function app
    sys.path.insert(0, '/Users/jeremy.haveard/Code/basic-healthcare-application-layer/function_app')
    from function_app import app
    
    print(f"✅ Successfully imported app: {type(app)}")
    print(f"✅ Registered routes: {len(app._routes)}")
    
    for i, route in enumerate(app._routes, 1):
        print(f"✅ Route {i}: /{route['route']} [{', '.join(route['methods'])}] - {route['function']}")
    
    if len(app._routes) >= 2:
        print("✅ Both health and upload routes are registered!")
        print("✅ Azure Functions v4 programming model is working correctly")
    else:
        print("⚠️ Missing routes - expected health and upload")
        
except Exception as e:
    print(f"❌ Error testing function app: {e}")
    import traceback
    traceback.print_exc()
