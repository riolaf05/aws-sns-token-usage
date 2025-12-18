import json
import boto3
import os
from datetime import datetime
from decimal import Decimal

dynamodb = boto3.resource('dynamodb')
table_name = os.environ['DYNAMODB_TABLE']
table = dynamodb.Table(table_name)

def lambda_handler(event, context):
    """
    Lambda function triggered by SNS to validate and store token usage number in DynamoDB
    """
    try:
        # Parse SNS message
        for record in event['Records']:
            if record['EventSource'] == 'aws:sns':
                message = record['Sns']['Message']
                
                # Try to convert message to number
                try:
                    token_usage = Decimal(str(message))
                    
                    # Validate that it's a valid number
                    if token_usage < 0:
                        print(f"Invalid number received: {message}")
                        return {
                            'statusCode': 400,
                            'body': json.dumps({'error': 'Invalid number. Must be a positive number.'})
                        }
                    
                    # Get existing value from DynamoDB
                    timestamp = datetime.utcnow().isoformat()
                    
                    try:
                        existing_item = table.get_item(Key={'id': 'latest'})
                        if 'Item' in existing_item:
                            # Add new value to existing value
                            existing_value = existing_item['Item'].get('totalTokenUsage', Decimal('0'))
                            new_total = existing_value + token_usage
                        else:
                            # First value
                            new_total = token_usage
                    except Exception:
                        # If error reading, start with new value
                        new_total = token_usage
                    
                    # Store updated total in DynamoDB
                    response = table.put_item(
                        Item={
                            'id': 'latest',  # Using a fixed ID to always update the same record
                            'totalTokenUsage': new_total,
                            'timestamp': timestamp
                        }
                    )
                    
                    print(f"Successfully stored token usage: {new_total} (added {token_usage}) at {timestamp}")
                    
                    return {
                        'statusCode': 200,
                        'body': json.dumps({
                            'message': 'Token usage stored successfully',
                            'totalTokenUsage': float(new_total),
                            'addedValue': float(token_usage),
                            'timestamp': timestamp
                        })
                    }
                    
                except ValueError:
                    print(f"Message is not a valid number: {message}")
                    return {
                        'statusCode': 400,
                        'body': json.dumps({'error': f'Message "{message}" is not a valid number'})
                    }
                    
    except Exception as e:
        print(f"Error processing SNS message: {str(e)}")
        return {
            'statusCode': 500,
            'body': json.dumps({'error': f'Internal error: {str(e)}'})
        }
