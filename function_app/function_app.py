import logging
import json
from datetime import datetime
from azure.storage.blob import BlobServiceClient
import azure.functions as func
import os

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

# Log startup
print("Starting Azure Functions v4 application...")
logger.info("Azure Functions v4 app initialization starting")

# Azure Functions v4 Programming Model
app = func.FunctionApp()

# Log that the app is being initialized
print("Azure Functions v4 app created")
logger.info("Azure Functions v4 app initialized with HTTP routes")

@app.route(route="health", methods=["GET"], auth_level=func.AuthLevel.ANONYMOUS)
def health_check(req: func.HttpRequest) -> func.HttpResponse:
    """
    Health check endpoint that returns a 200 status with hello world message.
    This function is used to verify the API is running properly.
    """
    print('Health check endpoint was called.')
    logger.info('Health check endpoint was called.')
    
    response_data = {
        "status": "healthy",
        "message": "Hello World",
        "timestamp": datetime.utcnow().isoformat(),
        "service": "Healthcare File API v4"
    }
    
    return func.HttpResponse(
        json.dumps(response_data),
        status_code=200,
        headers={"Content-Type": "application/json"}
    )

@app.route(route="upload", methods=["POST"], auth_level=func.AuthLevel.ANONYMOUS)
def upload_file(req: func.HttpRequest) -> func.HttpResponse:
    """
    File upload endpoint that receives a file from another application
    and saves it to Azure Blob Storage.
    """
    print('File upload endpoint was called.')
    logging.info('File upload endpoint was called.')
    
    try:
        # Get the uploaded file
        files = req.files
        if not files:
            return func.HttpResponse(
                json.dumps({"error": "No file provided"}),
                status_code=400,
                headers={"Content-Type": "application/json"}
            )
        
        # Get the first file from the request
        file = files.get('file')
        if not file:
            return func.HttpResponse(
                json.dumps({"error": "No file found with key 'file'"}),
                status_code=400,
                headers={"Content-Type": "application/json"}
            )
        
        # Generate a unique filename
        original_filename = file.filename if file.filename else "uploaded_file"
        timestamp = datetime.utcnow().strftime("%Y%m%d_%H%M%S")
        blob_name = f"{timestamp}_{original_filename}"
        
        # Get Azure Storage connection string from environment
        connection_string = os.environ.get('AZURE_STORAGE_CONNECTION_STRING')
        if not connection_string:
            logging.error("AZURE_STORAGE_CONNECTION_STRING not found in environment variables")
            return func.HttpResponse(
                json.dumps({"error": "Storage configuration error"}),
                status_code=500,
                headers={"Content-Type": "application/json"}
            )
        
        # Get container name from environment
        container_name = os.environ.get('HEALTHCARE_CONTAINER_NAME', 'healthcare-files')
        
        # Upload file to blob storage
        blob_service_client = BlobServiceClient.from_connection_string(connection_string)
        blob_client = blob_service_client.get_blob_client(
            container=container_name, 
            blob=blob_name
        )
        
        # Read and upload file content
        file_content = file.read()
        blob_client.upload_blob(file_content, overwrite=True)
        
        # Get the blob URL
        blob_url = blob_client.url
        
        logging.info(f'Successfully uploaded file: {blob_name}')
        
        response_data = {
            "message": "File uploaded successfully",
            "fileName": blob_name,
            "originalFileName": original_filename,
            "blobUrl": blob_url,
            "timestamp": datetime.utcnow().isoformat(),
            "fileSize": len(file_content)
        }
        
        return func.HttpResponse(
            json.dumps(response_data),
            status_code=200,
            headers={"Content-Type": "application/json"}
        )
        
    except Exception as e:
        logging.error(f'Error uploading file: {str(e)}')
        return func.HttpResponse(
            json.dumps({
                "error": "Internal server error",
                "message": str(e),
                "timestamp": datetime.utcnow().isoformat()
            }),
            status_code=500,
            headers={"Content-Type": "application/json"}
        )

# Export for Azure Functions runtime discovery
__all__ = ['app']

print("Functions registered and app ready for export")
logger.info("All functions registered and app ready for Azure runtime")
