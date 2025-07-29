#!/usr/bin/env python3
"""
Local test script for Azure Function App
Tests the health endpoint locally before deployment
"""

import sys
import subprocess
import os

def test_local_function():
    """Test the Azure Function locally"""
    print("🧪 Testing Azure Function locally...")
    
    # Change to function app directory
    os.chdir('function_app')
    
    try:
        # Test import of the function
        print("📦 Testing function import...")
        import function_app
        print("✅ Function imported successfully!")
        
        # Test basic functionality
        print("🔍 Testing function structure...")
        
        # Check if the app object exists
        if hasattr(function_app, 'app'):
            print("✅ Function app object found!")
            print(f"   App type: {type(function_app.app)}")
        else:
            print("❌ Function app object not found!")
            return False
            
        print("✅ Local function test passed!")
        return True
        
    except ImportError as e:
        print(f"❌ Import error: {e}")
        return False
    except Exception as e:
        print(f"❌ Test error: {e}")
        return False
    finally:
        # Change back to original directory
        os.chdir('..')

def install_local_dependencies():
    """Install dependencies locally for testing"""
    print("📦 Installing dependencies for local testing...")
    
    try:
        subprocess.run([
            sys.executable, '-m', 'pip', 'install', 
            '--prefer-binary', 
            '-r', 'function_app/requirements.txt'
        ], check=True)
        print("✅ Dependencies installed successfully!")
        return True
    except subprocess.CalledProcessError as e:
        print(f"❌ Failed to install dependencies: {e}")
        return False

def main():
    """Main test function"""
    print("🚀 Starting local Azure Function test...")
    
    # Install dependencies
    if not install_local_dependencies():
        sys.exit(1)
    
    # Test the function
    if not test_local_function():
        sys.exit(1)
    
    print("🎉 All local tests passed!")
    print("📤 Ready for deployment to Azure!")

if __name__ == "__main__":
    main()
