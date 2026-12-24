provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "Gitea"
      Environment = "Development"
      ManagedBy   = "terraform"
    }
  }
}

data "aws_partition" "current" {}