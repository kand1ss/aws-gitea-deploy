variable "aws_account_id" {
  description = "AWS account ID allowed to assume TerraformDeployer"
  type        = string
}

variable "bootstrap_principal_arn" {
  description = "IAM principal ARN used to run Bootstrap"
  type        = string
}

# Trust policy
data "aws_iam_policy_document" "terraform_deployer_trust" {
  statement {
    sid     = "AllowBootstrapPrincipal"
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "AWS"
      identifiers = [var.bootstrap_principal_arn]
    }
  }
}

# Terraform execution role
resource "aws_iam_role" "terraform_deployer" {
  name               = "TerraformDeployer"
  description        = "Role assumed by Terraform to manage infrastructure"
  assume_role_policy = data.aws_iam_policy_document.terraform_deployer_trust.json

  max_session_duration = 3600

  tags = {
    Name      = "TerraformDeployer"
    ManagedBy = "Terraform"
  }
}

# Permissions policy
data "aws_iam_policy_document" "terraform_deployer_permissions" {
  statement {
    sid    = "ManageNetworking"
    effect = "Allow"

    actions = [
      "ec2:CreateVpc",
      "ec2:DeleteVpc",
      "ec2:DescribeVpcs",
      "ec2:ModifyVpcAttribute",
      "ec2:CreateSubnet",
      "ec2:DeleteSubnet",
      "ec2:DescribeSubnets",
      "ec2:ModifySubnetAttribute",
      "ec2:CreateInternetGateway",
      "ec2:AttachInternetGateway",
      "ec2:DetachInternetGateway",
      "ec2:DeleteInternetGateway",
      "ec2:DescribeInternetGateways",
      "ec2:CreateRouteTable",
      "ec2:DeleteRouteTable",
      "ec2:DescribeRouteTables",
      "ec2:CreateRoute",
      "ec2:DeleteRoute",
      "ec2:AssociateRouteTable",
      "ec2:DisassociateRouteTable",
      "ec2:CreateSecurityGroup",
      "ec2:DeleteSecurityGroup",
      "ec2:DescribeSecurityGroups",
      "ec2:AuthorizeSecurityGroupIngress",
      "ec2:AuthorizeSecurityGroupEgress",
      "ec2:RevokeSecurityGroupIngress",
      "ec2:RevokeSecurityGroupEgress",
      "ec2:DescribeSecurityGroupRules",
      "ec2:DescribeNetworkInterfaces",
      "ec2:DescribeAvailabilityZones",
      "ec2:DescribeImages",
      "ec2:DescribeInstanceTypes",
      "ec2:DescribeVpcAttribute",
      "ec2:DescribeTags",
      "ec2:DescribeInstanceAttribute",
      "ec2:DescribeVolumes",
      "ec2:DescribeInstanceCreditSpecifications",
      "ec2:ImportKeyPair",
      "ec2:DescribeKeyPairs",
      "ec2:DeleteKeyPair"
    ]

    resources = ["*"]
  }

  statement {
    sid    = "ManageCompute"
    effect = "Allow"

    actions = [
      "ec2:RunInstances",
      "ec2:TerminateInstances",
      "ec2:DescribeInstances",
      "ec2:DescribeInstanceStatus",
      "ec2:CreateTags",
      "ec2:DeleteTags"
    ]

    resources = ["*"]
  }

  statement {
    sid    = "ManageRoles"
    effect = "Allow"

    actions = [
      "iam:CreateRole",
      "iam:TagRole",
      "iam:GetRole",
      "iam:ListRolePolicies",
      "iam:ListAttachedRolePolicies",
      "iam:ListInstanceProfilesForRole",
      "iam:DeleteRole",
      "iam:CreateInstanceProfile",
      "iam:TagInstanceProfile",
      "iam:GetInstanceProfile",
      "iam:AttachRolePolicy",
      "iam:DeleteInstanceProfile",
      "iam:AddRoleToInstanceProfile",
      "iam:PassRole",
      "iam:DetachRolePolicy",
      "iam:RemoveRoleFromInstanceProfile",
      "iam:DetachRole",
    ]

    resources = ["*"]
  }

  statement {
    sid    = "PassGiteaInstanceRole"
    effect = "Allow"

    actions = [
      "iam:PassRole"
    ]

    resources = [
      "arn:aws:iam::${var.aws_account_id}:role/GiteaEC2Role"
    ]
  }

  statement {
    sid    = "ReadUbuntuAMIParameters"
    effect = "Allow"

    actions = [
      "ssm:GetParameter"
    ]

    resources = [
      "arn:aws:ssm:*::parameter/aws/service/canonical/ubuntu/server/*"
    ]
  }
}

resource "aws_iam_policy" "terraform_deployer" {
  name        = "TerraformDeployerPolicy"
  description = "Permissions for Terraform infrastructure provisioning"

  policy = data.aws_iam_policy_document.terraform_deployer_permissions.json

  tags = {
    ManagedBy = "Terraform"
  }
}

resource "aws_iam_role_policy_attachment" "terraform_deployer" {
  role       = aws_iam_role.terraform_deployer.name
  policy_arn = aws_iam_policy.terraform_deployer.arn
}

output "terraform_deployer_role_arn" {
  description = "ARN of the TerraformDeployer role"
  value       = aws_iam_role.terraform_deployer.arn
}