import azure.functions as func

app = func.FunctionApp()

@app.function_name(name="SimpleTest")
@app.route(route="simple", auth_level=func.AuthLevel.ANONYMOUS)
def simple_test(req: func.HttpRequest) -> func.HttpResponse:
    return func.HttpResponse("Hello from Azure Functions v4! Simple test working.", status_code=200)
