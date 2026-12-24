terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~>6.75"
    }
  }

  backend "s3" {
    bucket       = "gitea-terraform-state-089eade5"
    key          = "terraform/infrastructure/terraform.tfstate"
    region       = "eu-north-1"

    encrypt      = true
    kms_key_id   = "arn:aws:kms:eu-north-1:910445067973:key/5aca26b5-a748-4bd1-bbfd-e60c24255564"
    use_lockfile = true
  }

  required_version = ">= 1.2"
}