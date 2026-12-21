terraform {
  required_version = ">= 1.5.0"

  backend "s3" {
    bucket       = "fashion-cube-terraform-state-618687953624"
    key          = "fashion-cube/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }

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

# Fetch existing EC2 configuration
data "aws_instance" "existing" {
  instance_id = "i-01f5802d7e8c82b2c"
}

# Fetch existing IAM roles
data "aws_iam_role" "ec2_existing" {
  name = "FashionCubeEC2Role"
}

data "aws_iam_role" "github_existing" {
  name = "GitHubActionsECRRole"
}

# Existing ECR repository
resource "aws_ecr_repository" "fashion_cube" {
  name = "product-api"

  lifecycle {
    prevent_destroy = true
    ignore_changes  = all
  }
}

# Existing EC2 instance
resource "aws_instance" "fashion_cube" {
  ami           = data.aws_instance.existing.ami
  instance_type = data.aws_instance.existing.instance_type

  lifecycle {
    prevent_destroy = true
    ignore_changes  = all
  }
}

# Existing EC2 IAM role
resource "aws_iam_role" "ec2_role" {
  name               = "FashionCubeEC2Role"
  assume_role_policy = data.aws_iam_role.ec2_existing.assume_role_policy

  lifecycle {
    prevent_destroy = true
    ignore_changes  = all
  }
}

# Existing GitHub Actions IAM role
resource "aws_iam_role" "github_actions" {
  name               = "GitHubActionsECRRole"
  assume_role_policy = data.aws_iam_role.github_existing.assume_role_policy

  lifecycle {
    prevent_destroy = true
    ignore_changes  = all
  }
}

# Import existing resources into Terraform
import {
  to = aws_ecr_repository.fashion_cube
  id = "product-api"
}

import {
  to = aws_instance.fashion_cube
  id = "i-01f5802d7e8c82b2c"
}

import {
  to = aws_iam_role.ec2_role
  id = "FashionCubeEC2Role"
}

import {
  to = aws_iam_role.github_actions
  id = "GitHubActionsECRRole"
}

# Existing EC2 Security Group
resource "aws_security_group" "fashion_cube" {
  name = "fashion-cube-sg"

  lifecycle {
    prevent_destroy = true
    ignore_changes  = all
  }
}

import {
  to = aws_security_group.fashion_cube
  id = "sg-0efa9e3536bf15d2f"
}

resource "aws_iam_instance_profile" "ec2_profile" {
  name = "FashionCubeEC2Role"

  lifecycle {
    prevent_destroy = true
    ignore_changes  = all
  }
}

import {
  to = aws_iam_instance_profile.ec2_profile
  id = "FashionCubeEC2Role"
}

resource "aws_iam_role_policy_attachment" "ec2_ecr_readonly" {
  role       = "FashionCubeEC2Role"
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"

  lifecycle {
    prevent_destroy = true
  }
}

import {
  to = aws_iam_role_policy_attachment.ec2_ecr_readonly
  id = "FashionCubeEC2Role/arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}
resource "aws_iam_openid_connect_provider" "github" {
  url = "https://token.actions.githubusercontent.com"

  client_id_list = ["sts.amazonaws.com"]

  lifecycle {
    prevent_destroy = true
    ignore_changes  = all
  }
}

import {
  to = aws_iam_openid_connect_provider.github
  id = "arn:aws:iam::618687953624:oidc-provider/token.actions.githubusercontent.com"
}
resource "aws_iam_role_policy_attachment" "github_ecr_push" {
  role       = "GitHubActionsECRRole"
  policy_arn = "arn:aws:iam::618687953624:policy/GitHubActionsECRPushPolicy"

  lifecycle {
    prevent_destroy = true
  }
}

import {
  to = aws_iam_role_policy_attachment.github_ecr_push
  id = "GitHubActionsECRRole/arn:aws:iam::618687953624:policy/GitHubActionsECRPushPolicy"
}

# SSH inbound rule
resource "aws_vpc_security_group_ingress_rule" "ssh" {
  security_group_id = "sg-0efa9e3536bf15d2f"
  cidr_ipv4         = "182.75.187.238/32"
  from_port         = 22
  to_port           = 22
  ip_protocol       = "tcp"

  lifecycle {
    prevent_destroy = true
  }
}

import {
  to = aws_vpc_security_group_ingress_rule.ssh
  id = "sgr-0260c67f6e795f51c"
}

# HTTP inbound rule
resource "aws_vpc_security_group_ingress_rule" "http" {
  security_group_id = "sg-0efa9e3536bf15d2f"
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"

  lifecycle {
    prevent_destroy = true
  }
}

import {
  to = aws_vpc_security_group_ingress_rule.http
  id = "sgr-099831fe1d80c5647"
}

# All outbound traffic
resource "aws_vpc_security_group_egress_rule" "all_outbound" {
  security_group_id = "sg-0efa9e3536bf15d2f"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"

  lifecycle {
    prevent_destroy = true
  }
}

import {
  to = aws_vpc_security_group_egress_rule.all_outbound
  id = "sgr-081918edd216a1f74"
}

# New EC2 instance managed by Terraform
resource "aws_instance" "fashion_cube_new" {
  ami                         = data.aws_instance.existing.ami
  instance_type               = data.aws_instance.existing.instance_type
  subnet_id                   = "subnet-0f1c796b38c1ed062"
  associate_public_ip_address = true

  vpc_security_group_ids = [
    "sg-0efa9e3536bf15d2f"
  ]

  iam_instance_profile = aws_iam_instance_profile.ec2_profile.name

  user_data = <<-EOF
    #!/bin/bash
    set -e

    apt-get update -y
    apt-get install -y docker.io awscli

    systemctl enable docker
    systemctl start docker

    aws ecr get-login-password --region us-east-1 | docker login \
      --username AWS \
      --password-stdin 618687953624.dkr.ecr.us-east-1.amazonaws.com

    docker pull 618687953624.dkr.ecr.us-east-1.amazonaws.com/product-api:latest

    docker run -d \
      --name fashion-cube \
      --restart unless-stopped \
      -p 80:80 \
      618687953624.dkr.ecr.us-east-1.amazonaws.com/product-api:latest
  EOF

  tags = {
    Name = "fashion-cube-terraform"
  }
}
