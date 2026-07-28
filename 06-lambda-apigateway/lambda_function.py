import json

def lambda_handler(event, context):
    print("Received event:", json.dumps(event))
    
    # Path routing logic or method checking can be done here
    path = event.get('rawPath', event.get('path', '/'))
    http_method = event.get('requestContext', {}).get('http', {}).get('method', 'GET')

    return {
        'statusCode': 200,
        'headers': {
            'Content-Type': 'application/json'
        },
        'body': json.dumps({
            'message': 'Hello from AWS Lambda inside API Gateway!',
            'path': path,
            'method': http_method
        })
    }
