data "aws_partition" "current" {}
data "aws_caller_identity" "current" {}

locals {
  gitea_role_name = "gitea-ec2"
  gitea_role_path = "/gitea/"

  gitea_role_arn             = "arn:aws:iam::${var.aws_account_id}:role${local.gitea_role_path}${local.gitea_role_name}"
  gitea_instance_profile_arn = "arn:aws:iam::${var.aws_account_id}:instance-profile${local.gitea_role_path}${local.gitea_role_name}"
}

locals {
  allowed_networking_tag_keys = [
    "Project",
    "Name",
    "ManagedBy",
    "Environment"
  ]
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
data "aws_iam_policy_document" "deployer_networking_permissions" {
  statement {
    sid    = "DescribeNetworking"
    effect = "Allow"

    actions = [
      "ec2:DescribeVpcs",
      "ec2:DescribeSubnets",
      "ec2:DescribeInternetGateways",
      "ec2:DescribeRouteTables",
      "ec2:DescribeSecurityGroups",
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
      "ec2:DescribeKeyPairs"
    ]

    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = [var.aws_region]
    }
  }

  statement {
    sid    = "CreateGiteaVpc"
    effect = "Allow"

    actions = [
      "ec2:CreateVpc"
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${var.aws_account_id}:vpc/*"
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/Project"
      values   = ["Gitea"]
    }

    condition {
      test     = "ForAllValues:StringEquals"
      variable = "aws:TagKeys"
      values   = local.allowed_networking_tag_keys
    }
  }

  statement {
    sid    = "ManageGiteaVpc"
    effect = "Allow"

    actions = [
      "ec2:DeleteVpc",
      "ec2:ModifyVpcAttribute"
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${var.aws_account_id}:vpc/*"
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/Project"
      values   = ["Gitea"]
    }
  }

  statement {
    sid    = "CreateGiteaSubnet"
    effect = "Allow"

    actions = ["ec2:CreateSubnet"]
    resources = [
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${var.aws_account_id}:subnet/*"
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/Project"
      values   = ["Gitea"]
    }

    condition {
      test     = "ForAllValues:StringEquals"
      variable = "aws:TagKeys"
      values   = local.allowed_networking_tag_keys
    }
  }

  statement {
    sid    = "CreateGiteaSubnetInGiteaVpc"
    effect = "Allow"

    actions = ["ec2:CreateSubnet"]
    resources = [
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${var.aws_account_id}:vpc/*"
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/Project"
      values   = ["Gitea"]
    }
  }

  statement {
    sid    = "ManageGiteaSubnet"
    effect = "Allow"

    actions = [
      "ec2:DeleteSubnet",
      "ec2:ModifySubnetAttribute"
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${var.aws_account_id}:subnet/*"
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/Project"
      values   = ["Gitea"]
    }
  }

  statement {
    sid    = "CreateGiteaInternetGateway"
    effect = "Allow"

    actions = [
      "ec2:CreateInternetGateway"
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${var.aws_account_id}:internet-gateway/*"
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/Project"
      values   = ["Gitea"]
    }

    condition {
      test     = "ForAllValues:StringEquals"
      variable = "aws:TagKeys"
      values   = local.allowed_networking_tag_keys
    }
  }

  statement {
    sid    = "DeleteGiteaInternetGateway"
    effect = "Allow"

    actions = ["ec2:DeleteInternetGateway"]
    resources = [
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${var.aws_account_id}:internet-gateway/*"
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/Project"
      values   = ["Gitea"]
    }
  }

  statement {
    sid    = "ManageGiteaInternetGatewayAttachment"
    effect = "Allow"

    actions = [
      "ec2:AttachInternetGateway",
      "ec2:DetachInternetGateway"
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${var.aws_account_id}:internet-gateway/*",
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${var.aws_account_id}:vpc/*"
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/Project"
      values   = ["Gitea"]
    }
  }

  statement {
    sid    = "CreateGiteaRouteTable"
    effect = "Allow"

    actions = [
      "ec2:CreateRouteTable"
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${var.aws_account_id}:route-table/*",
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/Project"
      values   = ["Gitea"]
    }

    condition {
      test     = "ForAllValues:StringEquals"
      variable = "aws:TagKeys"
      values   = local.allowed_networking_tag_keys
    }
  }

  statement {
    sid    = "CreateGiteaRouteTableInGiteaVpc"
    effect = "Allow"

    actions = [
      "ec2:CreateRouteTable"
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${var.aws_account_id}:vpc/*"
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/Project"
      values   = ["Gitea"]
    }
  }

  statement {
    sid    = "ManageGiteaRouteTable"
    effect = "Allow"

    actions = [
      "ec2:DeleteRouteTable",
      "ec2:CreateRoute",
      "ec2:DeleteRoute",
      "ec2:ReplaceRoute"
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${var.aws_account_id}:route-table/*"
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/Project"
      values   = ["Gitea"]
    }
  }

  statement {
    sid    = "AssociateGiteaRouteTable"
    effect = "Allow"

    actions = [
      "ec2:AssociateRouteTable",
      "ec2:DisassociateRouteTable"
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${var.aws_account_id}:route-table/*",
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${var.aws_account_id}:subnet/*"
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/Project"
      values   = ["Gitea"]
    }
  }

  statement {
    sid    = "CreateGiteaSecurityGroup"
    effect = "Allow"

    actions = [
      "ec2:CreateSecurityGroup"
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${var.aws_account_id}:security-group/*",
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/Project"
      values   = ["Gitea"]
    }

    condition {
      test     = "ForAllValues:StringEquals"
      variable = "aws:TagKeys"
      values   = local.allowed_networking_tag_keys
    }
  }

  statement {
    sid    = "CreateGiteaSecurityGroupInGiteaVpc"
    effect = "Allow"

    actions = [
      "ec2:CreateSecurityGroup"
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${var.aws_account_id}:vpc/*"
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/Project"
      values   = ["Gitea"]
    }
  }

  statement {
    sid    = "ManageGiteaSecurityGroup"
    effect = "Allow"

    actions = [
      "ec2:DeleteSecurityGroup",
      "ec2:AuthorizeSecurityGroupIngress",
      "ec2:AuthorizeSecurityGroupEgress",
      "ec2:RevokeSecurityGroupIngress",
      "ec2:RevokeSecurityGroupEgress"
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${var.aws_account_id}:security-group/*"
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/Project"
      values   = ["Gitea"]
    }
  }

  statement {
    sid    = "ManageGiteaSecurityGroupRules"
    effect = "Allow"

    actions = [
      "ec2:AuthorizeSecurityGroupIngress",
      "ec2:AuthorizeSecurityGroupEgress"
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${var.aws_account_id}:security-group-rule/*"
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/Project"
      values   = ["Gitea"]
    }
  }
}

data "aws_iam_policy_document" "deployer_networking_tags_permissions" {
  statement {
    sid    = "TagGiteaNetworkingOnCreation"
    effect = "Allow"

    actions = [
      "ec2:CreateTags"
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${var.aws_account_id}:vpc/*",
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${var.aws_account_id}:subnet/*",
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${var.aws_account_id}:internet-gateway/*",
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${var.aws_account_id}:route-table/*",
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${var.aws_account_id}:security-group/*"
    ]

    condition {
      test     = "StringEquals"
      variable = "ec2:CreateAction"
      values = [
        "CreateVpc",
        "CreateSubnet",
        "CreateInternetGateway",
        "CreateRouteTable",
        "CreateSecurityGroup"
      ]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/Project"
      values   = ["Gitea"]
    }

    condition {
      test     = "ForAllValues:StringEquals"
      variable = "aws:TagKeys"
      values   = local.allowed_networking_tag_keys
    }
  }

  statement {
    sid    = "TagGiteaSecurityGroupRulesOnCreation"
    effect = "Allow"

    actions = [
      "ec2:CreateTags"
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${var.aws_account_id}:security-group-rule/*"
    ]

    condition {
      test     = "StringEquals"
      variable = "ec2:CreateAction"

      values = [
        "AuthorizeSecurityGroupIngress",
        "AuthorizeSecurityGroupEgress"
      ]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/Project"
      values   = ["Gitea"]
    }

    condition {
      test     = "ForAllValues:StringEquals"
      variable = "aws:TagKeys"

      values = [
        "Project",
        "ManagedBy",
        "Environment"
      ]
    }
  }

  statement {
    sid    = "TagGiteaDefaultSecurityGroups"
    effect = "Allow"

    actions = [
      "ec2:CreateTags"
    ]

    resources = [
      "arn:aws:ec2:${var.aws_region}:${var.aws_account_id}:security-group/*"
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/Project"
      values   = ["Gitea"]
    }

    condition {
      test     = "ForAllValues:StringEquals"
      variable = "aws:TagKeys"

      values = [
        "Name",
        "Project",
        "Environment",
        "ManagedBy"
      ]
    }
  }

  statement {
    sid    = "TagGiteaSecurityGroups"
    effect = "Allow"

    actions = [
      "ec2:CreateTags"
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${var.aws_account_id}:security-group/*"
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/Project"
      values   = ["Gitea"]
    }

    condition {
      test     = "ForAllValues:StringEquals"
      variable = "aws:TagKeys"

      values = [
        "Name",
        "Project",
        "ManagedBy",
        "Environment"
      ]
    }
  }
}

data "aws_iam_policy_document" "deployer_compute_permissions" {
  statement {
    sid    = "DescribeCompute"
    effect = "Allow"

    actions = [
      "ec2:DescribeInstances",
      "ec2:DescribeInstanceStatus"
    ]

    resources = ["*"]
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
    sid    = "RunGiteaInstance"
    effect = "Allow"

    actions = [
      "ec2:RunInstances"
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:instance/*"
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/Project"
      values   = ["Gitea"]
    }

    condition {
      test     = "StringEquals"
      variable = "ec2:InstanceType"
      values   = [var.instance_type]
    }
  }

  statement {
    sid    = "MonitorGiteaInstance"
    effect = "Allow"

    actions = [
      "ec2:MonitorInstances",
      "ec2:UnmonitorInstances"
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:instance/*"
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/Project"
      values   = ["Gitea"]
    }

    condition {
      test     = "StringEquals"
      variable = "ec2:InstanceType"
      values   = [var.instance_type]
    }
  }

  statement {
    sid    = "RunGiteaInstanceDependencies"
    effect = "Allow"

    actions = [
      "ec2:RunInstances"
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}::image/*",
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:subnet/*",
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:security-group/*",
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:network-interface/*",
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:volume/*"
    ]
  }

  statement {
    sid    = "TagComputeResourcesOnLaunch"
    effect = "Allow"

    actions = [
      "ec2:CreateTags"
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:instance/*",
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:volume/*"
    ]

    condition {
      test     = "StringEquals"
      variable = "ec2:CreateAction"
      values   = ["RunInstances"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/Project"
      values   = ["Gitea"]
    }

    condition {
      test     = "ForAllValues:StringEquals"
      variable = "aws:TagKeys"
      values = [
        "Name",
        "Environment",
        "Project",
        "ManagedBy",
        "AnsibleRoleApplication",
        "AnsibleRoleDatabase",
        "DatabaseWriteEndpoint"
      ]
    }
  }

  statement {
    sid    = "ManageGiteaInstanceTags"
    effect = "Allow"

    actions = [
      "ec2:CreateTags",
      "ec2:DeleteTags"
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:instance/*"
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/Project"
      values   = ["Gitea"]
    }

    condition {
      test     = "ForAllValues:StringEquals"
      variable = "aws:TagKeys"
      values = [
        "Name",
        "Project",
        "Environment",
        "AnsibleRoleApplication",
        "AnsibleRoleDatabase",
        "DatabaseWriteEndpoint"
      ]
    }
  }

  statement {
    sid    = "TerminateGiteaInstances"
    effect = "Allow"

    actions = [
      "ec2:TerminateInstances"
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:instance/*"
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/Project"
      values   = ["Gitea"]
    }
  }
}

data "aws_iam_policy_document" "deployer_iam_permissions" {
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
}

data "aws_iam_policy_document" "deployer_ssm_permissions" {
  statement {
    sid    = "StartSessionOnGiteaInstances"
    effect = "Allow"

    actions = [
      "ssm:StartSession"
    ]

    resources = [
      "arn:aws:ec2:${var.aws_region}:${var.aws_account_id}:instance/*"
    ]

    condition {
      test     = "StringEquals"
      variable = "ssm:resourceTag/Project"
      values   = ["Gitea"]
    }
  }

  statement {
    sid    = "StartSessionWithShellDocument"
    effect = "Allow"

    actions = [
      "ssm:StartSession"
    ]

    resources = [
      "arn:aws:ssm:${var.aws_region}::document/SSM-SessionManagerRunShell"
    ]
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
    sid    = "DescribeSSMSessions"
    effect = "Allow"

    actions = [
      "ssm:DescribeSessions"
    ]

    resources = ["*"]
  }

  statement {
    sid    = "GetGiteaInstanceConnectionStatus"
    effect = "Allow"

    actions = [
      "ssm:GetConnectionStatus"
    ]

    resources = [
      "arn:aws:ec2:${var.aws_region}:${var.aws_account_id}:instance/*"
    ]

    condition {
      test     = "StringEquals"
      variable = "ssm:resourceTag/Project"
      values   = ["Gitea"]
    }
  }

  statement {
    sid    = "DescribeSSMInstanceInformation"
    effect = "Allow"

    actions = [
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
}

data "aws_iam_policy_document" "deployer_backend_permissions" {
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

resource "aws_iam_policy" "deployer_networking" {
  name        = "DeployerNetworkingPolicy"
  description = "Permissions for networking provisioning"

  policy = data.aws_iam_policy_document.deployer_networking_permissions.json

  tags = {
    ManagedBy = "Terraform"
  }
}

resource "aws_iam_policy" "deployer_networking_tags" {
  name        = "DeployerNetworkingTagsPolicy"
  description = "Permissions for networking tags provisioning"

  policy = data.aws_iam_policy_document.deployer_networking_tags_permissions.json

  tags = {
    ManagedBy = "Terraform"
  }
}

resource "aws_iam_policy" "deployer_compute" {
  name        = "DeployerComputePolicy"
  description = "Permissions for compute provisioning"

  policy = data.aws_iam_policy_document.deployer_compute_permissions.json

  tags = {
    ManagedBy = "Terraform"
  }
}

resource "aws_iam_policy" "deployer_iam" {
  name        = "DeployerIAMPolicy"
  description = "Permissions for IAM provisioning"

  policy = data.aws_iam_policy_document.deployer_iam_permissions.json

  tags = {
    ManagedBy = "Terraform"
  }
}

resource "aws_iam_policy" "deployer_ssm" {
  name        = "DeployerSSMPolicy"
  description = "Permissions for SSM provisioning"

  policy = data.aws_iam_policy_document.deployer_ssm_permissions.json

  tags = {
    ManagedBy = "Terraform"
  }
}

resource "aws_iam_policy" "deployer_backend" {
  name        = "DeployerBackendPolicy"
  description = "Permissions for backend access"

  policy = data.aws_iam_policy_document.deployer_ssm_permissions.json

  tags = {
    ManagedBy = "Terraform"
  }
}

resource "aws_iam_role_policy_attachment" "deployer_networking" {
  role       = aws_iam_role.deployer.name
  policy_arn = aws_iam_policy.deployer_networking.arn
}

resource "aws_iam_role_policy_attachment" "deployer_networking_tags" {
  role       = aws_iam_role.deployer.name
  policy_arn = aws_iam_policy.deployer_networking_tags.arn
}

resource "aws_iam_role_policy_attachment" "deployer_compute" {
  role       = aws_iam_role.deployer.name
  policy_arn = aws_iam_policy.deployer_compute.arn
}

resource "aws_iam_role_policy_attachment" "deployer_iam" {
  role       = aws_iam_role.deployer.name
  policy_arn = aws_iam_policy.deployer_iam.arn
}

resource "aws_iam_role_policy_attachment" "deployer_ssm" {
  role       = aws_iam_role.deployer.name
  policy_arn = aws_iam_policy.deployer_ssm.arn
}

resource "aws_iam_role_policy_attachment" "deployer_backend" {
  role       = aws_iam_role.deployer.name
  policy_arn = aws_iam_policy.deployer_backend.arn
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