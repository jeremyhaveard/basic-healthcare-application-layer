import azure.functions as func
import datetime
import json
import logging

app = func.FunctionApp()

@app.route(route="test", auth_level=func.AuthLevel.ANONYMOUS)
def test_function(req: func.HttpRequest) -> func.HttpResponse:
    logging.info('Python HTTP trigger function processed a request.')
    
    return func.HttpResponse(
        "Hello from Azure Functions v4! This is a test.",
        status_code=200
    )