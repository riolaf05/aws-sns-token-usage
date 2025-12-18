import json
import boto3
import os
from decimal import Decimal

dynamodb = boto3.resource('dynamodb')
table_name = os.environ['DYNAMODB_TABLE']
table = dynamodb.Table(table_name)

def lambda_handler(event, context):
    """
    Lambda function to read the latest token usage from DynamoDB
    Triggered by API Gateway GET request
    """
    try:
        # Get the latest token usage from DynamoDB
        response = table.get_item(
            Key={
                'id': 'latest'
            }
        )
        
        if 'Item' in response:
            item = response['Item']
            
            # Convert Decimal to float for JSON serialization
            token_usage = item.get('totalTokenUsage')
            if isinstance(token_usage, Decimal):
                token_usage = float(token_usage)
            
            return {
                'statusCode': 200,
                'headers': {
                    'Content-Type': 'application/json',
                    'Access-Control-Allow-Origin': '*'
                },
                'body': json.dumps({
                    'totalTokenUsage': token_usage,
                    'timestamp': item.get('timestamp')
                })
            }
        else:
            return {
                'statusCode': 404,
                'headers': {
                    'Content-Type': 'application/json',
                    'Access-Control-Allow-Origin': '*'
                },
                'body': json.dumps({
                    'message': 'No token usage data found'
                })
            }
            
    except Exception as e:
        print(f"Error reading from DynamoDB: {str(e)}")
        return {
            'statusCode': 500,
            'headers': {
                'Content-Type': 'application/json',
                'Access-Control-Allow-Origin': '*'
            },
            'body': json.dumps({
                'error': f'Internal error: {str(e)}'
            })
        }
