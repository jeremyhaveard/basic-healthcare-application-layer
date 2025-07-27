import logging
import json
from datetime import datetime
import azure.functions as func

app = func.FunctionApp()

@app.route(route="health", auth_level=func.AuthLevel.ANONYMOUS)
def health_check(req: func.HttpRequest) -> func.HttpResponse:
    logging.info('Health check endpoint was called.')  # redeploy trigger
    response_data = {
        "status": "healthy",
        "message": "Hello World",
        "timestamp": datetime.utcnow().isoformat(),
        "service": "Healthcare File API"
    }
    return func.HttpResponse(
        json.dumps(response_data),
        status_code=200,
        headers={"Content-Type": "application/json"}
    )
