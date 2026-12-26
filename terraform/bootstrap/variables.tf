variable "alert_email" {
  description = "Email address for AWS Budget notifications"
  type        = string

  validation {
    condition     = can(regex("^[^@]+@[^@]+\\.[^@]+$", var.alert_email))
    error_message = "A valid email address must be provided."
  }
}

variable "bootstrap_principal_arn" {
  description = "IAM principal ARN used to run Bootstrap"
  type        = string
}

variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "eu-central-1"
}

variable "instance_type" {
  type = string
}