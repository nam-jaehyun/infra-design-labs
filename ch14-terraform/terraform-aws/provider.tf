# provider.tf (14.7절): 14.6절의 provider.tf에 tls와 local을 더한다
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    tls   = { source = "hashicorp/tls" }
    local = { source = "hashicorp/local" }
  }
  required_version = ">= 1.0"
}

provider "aws" {
  region = "ap-northeast-2"
  # keys: env AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY
}
