variable "aws_account_id" {
  description = "AWS account ID allowed to assume Deployer"
  type        = string
}

variable "aws_region" {
  type = string
}

variable "instance_type" {
  type = string
}

variable "bootstrap_principal_arn" {
  description = "IAM principal ARN used to run Bootstrap"
  type        = string
}

variable "state_bucket_name" {
  type = string
}

variable "state_key" {
  type    = string
  default = "terraform/infrastructure/terraform.tfstate"
}

variable "ansible_ssm_bucket_name" {
  type = string
}

variable "terraform_backend_policy_arn" {
  type = string
}

variable "ansible_ssm_policy_arn" {
  type = string
}