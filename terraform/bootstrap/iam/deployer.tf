locals {
  gitea_role_name = "gitea-ec2"
  gitea_role_path = "/gitea/"

  gitea_role_arn             = "arn:aws:iam::${var.aws_account_id}:role${local.gitea_role_path}${local.gitea_role_name}"
  gitea_instance_profile_arn = "arn:aws:iam::${var.aws_account_id}:instance-profile${local.gitea_role_path}${local.gitea_role_name}"
}

# Trust policy
data "aws_iam_policy_document" "deployer_trust" {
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
resource "aws_iam_role" "deployer" {
  name               = "Deployer"
  description        = "Role assumed by Terraform to manage infrastructure"
  assume_role_policy = data.aws_iam_policy_document.deployer_trust.json

  max_session_duration = 3600

  tags = {
    Name      = "Deployer"
    ManagedBy = "Terraform"
  }
}

# Permissions policy
data "aws_iam_policy_document" "deployer_permissions" {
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

  # Create Gitea EC2 Role
  statement {
    sid    = "CreateGiteaRole"
    effect = "Allow"

    actions = [
      "iam:CreateRole",
      "iam:TagRole"
    ]

    resources = [
      local.gitea_role_arn
    ]
  }

  # Manage Gitea EC2 Role
  statement {
    sid    = "ManageGiteaRole"
    effect = "Allow"

    actions = [
      "iam:GetRole",
      "iam:DeleteRole",
      "iam:UpdateAssumeRolePolicy",
      "iam:ListRolePolicies",
      "iam:ListAttachedRolePolicies",
      "iam:ListRoleTags",
      "iam:UntagRole"
    ]

    resources = [
      local.gitea_role_arn
    ]
  }

  # Attach only AmazonSSMManagedInstanceCore
  statement {
    sid    = "AttachGiteaSSMPolicy"
    effect = "Allow"

    actions = [
      "iam:AttachRolePolicy",
      "iam:DetachRolePolicy"
    ]

    resources = [
      local.gitea_role_arn
    ]

    condition {
      test     = "ArnEquals"
      variable = "iam:PolicyARN"

      values = [
        "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
      ]
    }
  }

  # Create Gitea Instance Profile
  statement {
    sid    = "CreateGiteaInstanceProfile"
    effect = "Allow"

    actions = [
      "iam:CreateInstanceProfile",
      "iam:TagInstanceProfile"
    ]

    resources = [
      local.gitea_instance_profile_arn
    ]
  }

  # Manage Gitea Instance Profile
  statement {
    sid    = "ManageGiteaInstanceProfile"
    effect = "Allow"

    actions = [
      "iam:GetInstanceProfile",
      "iam:DeleteInstanceProfile",
      "iam:AddRoleToInstanceProfile",
      "iam:RemoveRoleFromInstanceProfile",
      "iam:ListInstanceProfileTags",
      "iam:UntagInstanceProfile"
    ]

    resources = [
      local.gitea_instance_profile_arn
    ]
  }

  # Pass Gitea Role to EC2
  statement {
    sid    = "PassGiteaRoleToEC2"
    effect = "Allow"

    actions = [
      "iam:PassRole"
    ]

    resources = [
      local.gitea_role_arn
    ]

    condition {
      test     = "StringEquals"
      variable = "iam:PassedToService"
      values   = ["ec2.amazonaws.com"]
    }
  }

  # List Instance Profiles associated with Gitea Role
  statement {
    sid    = "ListGiteaInstanceProfiles"
    effect = "Allow"

    actions = [
      "iam:ListInstanceProfilesForRole"
    ]

    resources = [
      local.gitea_role_arn
    ]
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

  statement {
    sid    = "TerraformStateBucketAccess"
    effect = "Allow"

    actions = [
      "s3:ListBucket"
    ]

    resources = [
      "arn:aws:s3:::${var.state_bucket_name}"
    ]
  }

  statement {
    sid    = "TerraformStateObjectAccess"
    effect = "Allow"

    actions = [
      "s3:GetObject",
      "s3:PutObject"
    ]

    resources = [
      "arn:aws:s3:::${var.state_bucket_name}/${var.state_key}"
    ]
  }

  statement {
    sid    = "TerraformStateLockAccess"
    effect = "Allow"

    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject"
    ]

    resources = [
      "arn:aws:s3:::${var.state_bucket_name}/${var.state_key}.tflock"
    ]
  }

  statement {
    sid    = "StartSSMSession"
    effect = "Allow"

    actions = [
      "ssm:StartSession"
    ]

    resources = [
      "arn:aws:ec2:${var.aws_region}:${var.aws_account_id}:instance/*",
      "arn:aws:ssm:${var.aws_region}::document/SSM-SessionManagerRunShell"
    ]

    condition {
      test     = "StringEquals"
      variable = "ssm:resourceTag/Project"
      values   = ["Gitea"]
    }
  }

  statement {
    sid    = "ManageSSMSessions"
    effect = "Allow"

    actions = [
      "ssm:TerminateSession",
      "ssm:ResumeSession"
    ]

    resources = [
      "arn:aws:ssm:${var.aws_region}:${var.aws_account_id}:session/*"
    ]
  }

  statement {
    sid    = "SSMReadOperations"
    effect = "Allow"

    actions = [
      "ssm:DescribeSessions",
      "ssm:GetConnectionStatus",
      "ssm:DescribeInstanceInformation"
    ]

    resources = ["*"]
  }

  statement {
    sid    = "SSMDataChannel"
    effect = "Allow"

    actions = [
      "ssmmessages:OpenDataChannel"
    ]

    resources = [
      "arn:aws:ssm:${var.aws_region}:${var.aws_account_id}:session/*"
    ]
  }

  statement {
    sid    = "AnsibleSSMBucketMetadata"
    effect = "Allow"

    actions = [
      "s3:ListBucket",
      "s3:GetBucketLocation"
    ]

    resources = [
      "arn:aws:s3:::${var.ansible_ssm_bucket_name}"
    ]
  }

  statement {
    sid    = "AnsibleSSMObjectAccess"
    effect = "Allow"

    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject"
    ]

    resources = [
      "arn:aws:s3:::${var.ansible_ssm_bucket_name}/i-*/*"
    ]
  }
}

resource "aws_iam_policy" "deployer" {
  name        = "DeployerPolicy"
  description = "Permissions for Terraform infrastructure provisioning"

  policy = data.aws_iam_policy_document.deployer_permissions.json

  tags = {
    ManagedBy = "Terraform"
  }
}

resource "aws_iam_role_policy_attachment" "deployer" {
  role       = aws_iam_role.deployer.name
  policy_arn = aws_iam_policy.deployer.arn
}

resource "aws_iam_role_policy_attachment" "ansible_ssm" {
  role       = aws_iam_role.deployer.name
  policy_arn = var.ansible_ssm_policy_arn
}

resource "aws_iam_role_policy_attachment" "terraform_backend" {
  role       = aws_iam_role.deployer.name
  policy_arn = var.terraform_backend_policy_arn
}

output "deployer_role_arn" {
  description = "ARN of the Deployer role"
  value       = aws_iam_role.deployer.arn
}