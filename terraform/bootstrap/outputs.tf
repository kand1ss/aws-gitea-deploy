output "aws_account_id" {
  description = "AWS Account ID used by Bootstrap"
  value       = data.aws_caller_identity.current.account_id
}

output "terraform_deployer_role_arn" {
  description = "ARN of TerraformDeployer IAM Role"
  value       = module.iam.terraform_deployer_role_arn
}