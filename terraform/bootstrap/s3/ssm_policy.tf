data "aws_iam_policy_document" "ansible_ssm" {

  statement {
    sid    = "ListSSMTransferBucket"
    effect = "Allow"

    actions = [
      "s3:ListBucket"
    ]

    resources = [
      aws_s3_bucket.ansible_ssm.arn
    ]

    condition {
      test     = "StringLike"
      variable = "s3:prefix"

      values = ["i-*"]
    }
  }

  statement {
    sid    = "ManageSSMTransferFiles"
    effect = "Allow"

    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject"
    ]

    resources = [
      "${aws_s3_bucket.ansible_ssm.arn}/i-*/*"
    ]
  }

  statement {
    sid    = "GetBucketLocation"
    effect = "Allow"

    actions = [
      "s3:GetBucketLocation"
    ]

    resources = [
      aws_s3_bucket.ansible_ssm.arn
    ]
  }

  statement {
    sid    = "UseAnsibleSSMKey"
    effect = "Allow"

    actions = [
      "kms:Encrypt",
      "kms:Decrypt",
      "kms:GenerateDataKey",
      "kms:DescribeKey"
    ]

    resources = [
      aws_kms_key.ansible_ssm.arn
    ]
  }
}

resource "aws_iam_policy" "ansible_ssm" {
  name        = "gitea-AnsibleSSMAccess"
  description = "Access to temporary Ansible SSM transfer objects"
  policy      = data.aws_iam_policy_document.ansible_ssm.json
}