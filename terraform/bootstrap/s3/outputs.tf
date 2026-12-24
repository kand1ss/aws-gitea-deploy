output "terraform_state_bucket" {
  description = "Terraform remote state bucket"
  value       = aws_s3_bucket.terraform_state.bucket
}

output "terraform_state_kms_key_arn" {
  description = "Terraform state encryption key"
  value       = aws_kms_key.terraform_state.arn
}

output "terraform_backend_policy_arn" {
  description = "IAM policy for Terraform backend access"
  value       = aws_iam_policy.terraform_backend.arn
}

output "ansible_ssm_bucket" {
  description = "Ansible SSM transfer bucket"
  value       = aws_s3_bucket.ansible_ssm.bucket
}

output "ansible_ssm_kms_key_arn" {
  description = "Ansible SSM encryption key"
  value       = aws_kms_key.ansible_ssm.arn
}

output "ansible_ssm_policy_arn" {
  description = "IAM policy for Ansible SSM access"
  value       = aws_iam_policy.ansible_ssm.arn
}