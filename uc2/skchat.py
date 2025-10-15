import azure.functions as func
from function_app import app
import logging

@app.function_name(name="skchat")
@app.route(route="skchat", auth_level=func.AuthLevel.ANONYMOUS)

def skchat(req: func.HttpRequest) -> func.HttpResponse:
    logging.info('Python HTTP trigger function processed a request.')
    chat = req.params.get('chat')
    if not chat:
        try:
            req_body = req.get_json()
        except ValueError:
            pass
        else:
            chat = req_body.get('chat')

    if chat:
        return func.HttpResponse(f"Hello, {chat}. This HTTP triggered function executed successfully.")
    else:
        return func.HttpResponse(
             "This HTTP triggered function executed successfully. Pass a name in the query string or in the request body for a personalized response.",
             status_code=200
        )