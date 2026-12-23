terraform {
  required_providers {
    aws = {
        source = "hashicorp/aws"
        version = "~>6.75"
    }

    http = {
      source  = "hashicorp/http"
      version = "~> 3.0"
    }
  }

  required_version = ">= 1.2"
}

provider "aws" {
  region              = var.aws_region
  allowed_account_ids = [var.aws_account_id]

  assume_role {
    role_arn     = var.deployer_role_arn
    session_name = "terraform-infrastructure"
  }

  default_tags {
    tags = { Project = "Gitea", ManagedBy = "terraform", Environment = "Development" }
  }
}