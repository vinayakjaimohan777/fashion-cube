
terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

# Existing ECR repository
resource "aws_ecr_repository" "fashion_cube" {
  name = "product-api"

  lifecycle {
    prevent_destroy = true
  }
}

# Existing EC2 IAM role
resource "aws_iam_role" "ec2_role" {
  name = "FashionCubeEC2Role"

  lifecycle {
    prevent_destroy = true
  }
}
