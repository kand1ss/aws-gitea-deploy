data "aws_caller_identity" "current" {}

module "iam" {
  source = "./iam"

  bootstrap_principal_arn = var.bootstrap_principal_arn
  aws_account_id          = data.aws_caller_identity.current.account_id
  aws_region              = var.aws_region
  instance_type           = var.instance_type

  ansible_ssm_bucket_name = module.s3.ansible_ssm_bucket
  state_bucket_name       = module.s3.terraform_state_bucket
  state_key               = "terraform/infrastructure/terraform.tfstate"

  terraform_backend_policy_arn = module.s3.terraform_backend_policy_arn
  ansible_ssm_policy_arn       = module.s3.ansible_ssm_policy_arn
}

resource "random_id" "suffix" {
  byte_length = 4
}

module "s3" {
  source        = "./s3"
  random_suffix = random_id.suffix.hex
}