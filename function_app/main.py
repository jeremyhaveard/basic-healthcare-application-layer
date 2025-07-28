"""
Entry point for Azure Functions v4 with Python.
This file imports the FunctionApp from function_app.py.
"""
from function_app import app

# This ensures Azure Functions runtime can find the app
__all__ = ['app']
