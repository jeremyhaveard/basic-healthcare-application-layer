import azure.functions as func
import logging

app = func.FunctionApp()

@app.route(route="health", auth_level=func.AuthLevel.ANONYMOUS)
def health(req: func.HttpRequest) -> func.HttpResponse:
    logging.info('Health check endpoint called.')
    
    return func.HttpResponse(
        "OK",
        status_code=200,
        headers={
            "Content-Type": "text/plain"
        }
    )
