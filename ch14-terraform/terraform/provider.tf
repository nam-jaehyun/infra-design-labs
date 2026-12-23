# provider.tf (14.1절)
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
  required_version = ">= 1.0"
}

provider "aws" {
  region = "ap-northeast-2"
  # keys: env AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY
}
