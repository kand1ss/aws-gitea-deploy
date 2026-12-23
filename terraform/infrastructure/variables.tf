variable "aws_region"     { type = string }
variable "aws_account_id" { type = string }

variable "deployer_role_arn" {
  description = "IAM Role ARN used by Terraform"
  type        = string
}

variable "instance_type" {
  description = "The architecture must match the AMI below (arm64 -> t3.*)"
  type        = string
  default     = "t3.micro"
}

variable "http_ingress_cidr" {
  description = "The CIDR from which port 80 is open—for example, 203.0.113.7/32. null = closed."
  type        = string
  default     = null
}