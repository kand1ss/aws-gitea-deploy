data "aws_caller_identity" "current" {}

module "iam" {
  source = "./iam"

  bootstrap_principal_arn = var.bootstrap_principal_arn
  aws_account_id          = data.aws_caller_identity.current.account_id
}