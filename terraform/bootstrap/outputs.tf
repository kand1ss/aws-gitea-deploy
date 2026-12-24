output "aws_account_id" {
  description = "AWS Account ID used by Bootstrap"
  value       = data.aws_caller_identity.current.account_id
}

output "deployer_role_arn" {
  description = "ARN of Deployer IAM Role"
  value       = module.iam.deployer_role_arn
}

output "state_bucket_name" {
  description = "Terraform state bucket name"
  value       = module.s3.terraform_state_bucket
}

output "state_bucket_key_arn" {
  description = "Terraform state encryption key"
  value       = module.s3.terraform_state_kms_key_arn
}

output "ansible_ssm_bucket_name" {
  description = "Ansible SSM bucket name"
  value       = module.s3.ansible_ssm_bucket
}

output "ansible_ssm_bucket_key_arn" {
  description = "Ansible SSM encryption key"
  value       = module.s3.ansible_ssm_kms_key_arn
}