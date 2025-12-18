terraform {
  backend "s3" {
    bucket = "vaf-terraform-state-bucket"
    key    = "aws-sns-token-usage/terraform.tfstate"
    region = "eu-central-2"
  }
}
