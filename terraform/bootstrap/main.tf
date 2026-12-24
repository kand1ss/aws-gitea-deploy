data "aws_caller_identity" "current" {}

module "iam" {
  source = "./iam"

  bootstrap_principal_arn = var.bootstrap_principal_arn
  aws_account_id          = data.aws_caller_identity.current.account_id
}

resource "random_id" "suffix" {
  byte_length = 4
}

module "s3" {
  source        = "./s3"
  random_suffix = random_id.suffix.hex
}