import logging
import json
from datetime import datetime
from azure.storage.blob import BlobServiceClient
import azure.functions as func
import os

app = func.FunctionApp()

@app.route(route="upload", auth_level=func.AuthLevel.ANONYMOUS)
def upload_file(req: func.HttpRequest) -> func.HttpResponse:
    logging.info('File upload endpoint was called.')
    try:
        files = req.files
        if not files:
            return func.HttpResponse(
                json.dumps({"error": "No file provided"}),
                status_code=400,
                headers={"Content-Type": "application/json"}
            )
        file = files.get('file')
        if not file:
            return func.HttpResponse(
                json.dumps({"error": "No file found with key 'file'"}),
                status_code=400,
                headers={"Content-Type": "application/json"}
            )
        original_filename = file.filename if file.filename else "uploaded_file"
        timestamp = datetime.utcnow().strftime("%Y%m%d_%H%M%S")
        blob_name = f"{timestamp}_{original_filename}"
        connection_string = os.environ.get('AZURE_STORAGE_CONNECTION_STRING')
        if not connection_string:
            logging.error("AZURE_STORAGE_CONNECTION_STRING not found in environment variables")
            return func.HttpResponse(
                json.dumps({"error": "Storage configuration error"}),
                status_code=500,
                headers={"Content-Type": "application/json"}
            )
        container_name = os.environ.get('HEALTHCARE_CONTAINER_NAME', 'healthcare-files')
        blob_service_client = BlobServiceClient.from_connection_string(connection_string)
        blob_client = blob_service_client.get_blob_client(
            container=container_name,
            blob=blob_name
        )
        file_content = file.read()
        blob_client.upload_blob(file_content, overwrite=True)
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
