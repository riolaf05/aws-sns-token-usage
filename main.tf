terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "eu-central-2"
}

# DynamoDB Table
resource "aws_dynamodb_table" "total_token_usage" {
  name         = "totalTokenUsage"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id"

  attribute {
    name = "id"
    type = "S"
  }

  tags = {
    Name    = "totalTokenUsage"
    PROJECT = "VAF"
  }
}

# SNS Topic
resource "aws_sns_topic" "total_token_usage" {
  name = "totalTokenUsage"

  tags = {
    Name    = "totalTokenUsage"
    PROJECT = "VAF"
  }
}

# IAM Role for Write Lambda
resource "aws_iam_role" "lambda_write_role" {
  name = "totalTokenUsage_write_lambda_role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })
}

# IAM Policy for Write Lambda
resource "aws_iam_role_policy" "lambda_write_policy" {
  name = "totalTokenUsage_write_lambda_policy"
  role = aws_iam_role.lambda_write_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:*:*:*"
      },
      {
        Effect = "Allow"
        Action = [
          "dynamodb:PutItem"
        ]
        Resource = aws_dynamodb_table.total_token_usage.arn
      }
    ]
  })
}

# Write Lambda Function
data "archive_file" "lambda_write_zip" {
  type        = "zip"
  source_file = "${path.module}/lambda_write.py"
  output_path = "${path.module}/lambda_write.zip"
}

resource "aws_lambda_function" "write_token_usage" {
  filename      = data.archive_file.lambda_write_zip.output_path
  function_name = "totalTokenUsage_write"
  role          = aws_iam_role.lambda_write_role.arn
  handler       = "lambda_write.lambda_handler"
  runtime       = "python3.11"

  source_code_hash = data.archive_file.lambda_write_zip.output_base64sha256

  environment {
    variables = {
      DYNAMODB_TABLE = aws_dynamodb_table.total_token_usage.name
    }
  }

  tags = {
    Name    = "totalTokenUsage_write"
    PROJECT = "VAF"
  }
}

# SNS Subscription to Write Lambda
resource "aws_sns_topic_subscription" "lambda_write_subscription" {
  topic_arn = aws_sns_topic.total_token_usage.arn
  protocol  = "lambda"
  endpoint  = aws_lambda_function.write_token_usage.arn
}

# Lambda Permission for SNS
resource "aws_lambda_permission" "allow_sns" {
  statement_id  = "AllowExecutionFromSNS"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.write_token_usage.function_name
  principal     = "sns.amazonaws.com"
  source_arn    = aws_sns_topic.total_token_usage.arn
}

# IAM Role for Read Lambda
resource "aws_iam_role" "lambda_read_role" {
  name = "totalTokenUsage_read_lambda_role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })
}

# IAM Policy for Read Lambda
resource "aws_iam_role_policy" "lambda_read_policy" {
  name = "totalTokenUsage_read_lambda_policy"
  role = aws_iam_role.lambda_read_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:*:*:*"
      },
      {
        Effect = "Allow"
        Action = [
          "dynamodb:GetItem",
          "dynamodb:Scan"
        ]
        Resource = aws_dynamodb_table.total_token_usage.arn
      }
    ]
  })
}

# Read Lambda Function
data "archive_file" "lambda_read_zip" {
  type        = "zip"
  source_file = "${path.module}/lambda_read.py"
  output_path = "${path.module}/lambda_read.zip"
}

resource "aws_lambda_function" "read_token_usage" {
  filename      = data.archive_file.lambda_read_zip.output_path
  function_name = "totalTokenUsage_read"
  role          = aws_iam_role.lambda_read_role.arn
  handler       = "lambda_read.lambda_handler"
  runtime       = "python3.11"

  source_code_hash = data.archive_file.lambda_read_zip.output_base64sha256

  environment {
    variables = {
      DYNAMODB_TABLE = aws_dynamodb_table.total_token_usage.name
    }
  }

  tags = {
    Name    = "totalTokenUsage_read"
    PROJECT = "VAF"
  }
}

# API Gateway REST API
resource "aws_api_gateway_rest_api" "token_usage_api" {
  name        = "totalTokenUsageAPI"
  description = "API for reading totalTokenUsage from DynamoDB"

  endpoint_configuration {
    types = ["REGIONAL"]
  }
}

# API Gateway Resource
resource "aws_api_gateway_resource" "token_usage_resource" {
  rest_api_id = aws_api_gateway_rest_api.token_usage_api.id
  parent_id   = aws_api_gateway_rest_api.token_usage_api.root_resource_id
  path_part   = "totalTokenUsage"
}

# API Gateway Method (GET)
resource "aws_api_gateway_method" "get_token_usage" {
  rest_api_id   = aws_api_gateway_rest_api.token_usage_api.id
  resource_id   = aws_api_gateway_resource.token_usage_resource.id
  http_method   = "GET"
  authorization = "NONE"
  api_key_required = true
}

# API Gateway Integration with Lambda
resource "aws_api_gateway_integration" "lambda_integration" {
  rest_api_id             = aws_api_gateway_rest_api.token_usage_api.id
  resource_id             = aws_api_gateway_resource.token_usage_resource.id
  http_method             = aws_api_gateway_method.get_token_usage.http_method
  integration_http_method = "POST"
  type                    = "AWS_PROXY"
  uri                     = aws_lambda_function.read_token_usage.invoke_arn
}

# Lambda Permission for API Gateway
resource "aws_lambda_permission" "allow_api_gateway" {
  statement_id  = "AllowExecutionFromAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.read_token_usage.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.token_usage_api.execution_arn}/*/*"
}

# API Gateway Deployment
resource "aws_api_gateway_deployment" "api_deployment" {
  rest_api_id = aws_api_gateway_rest_api.token_usage_api.id

  depends_on = [
    aws_api_gateway_integration.lambda_integration
  ]

  triggers = {
    redeployment = sha1(jsonencode([
      aws_api_gateway_resource.token_usage_resource.id,
      aws_api_gateway_method.get_token_usage.id,
      aws_api_gateway_integration.lambda_integration.id,
    ]))
  }

  lifecycle {
    create_before_destroy = true
  }
}

# API Gateway Stage
resource "aws_api_gateway_stage" "api_stage" {
  deployment_id = aws_api_gateway_deployment.api_deployment.id
  rest_api_id   = aws_api_gateway_rest_api.token_usage_api.id
  stage_name    = "prod"
}

# API Key
resource "aws_api_gateway_api_key" "api_key" {
  name    = "totalTokenUsage_api_key"
  enabled = true
}

# Usage Plan
resource "aws_api_gateway_usage_plan" "usage_plan" {
  name = "totalTokenUsage_usage_plan"

  api_stages {
    api_id = aws_api_gateway_rest_api.token_usage_api.id
    stage  = aws_api_gateway_stage.api_stage.stage_name
  }

  quota_settings {
    limit  = 10000
    period = "MONTH"
  }

  throttle_settings {
    burst_limit = 100
    rate_limit  = 50
  }
}

# Usage Plan Key (Associate API Key with Usage Plan)
resource "aws_api_gateway_usage_plan_key" "usage_plan_key" {
  key_id        = aws_api_gateway_api_key.api_key.id
  key_type      = "API_KEY"
  usage_plan_id = aws_api_gateway_usage_plan.usage_plan.id
}
