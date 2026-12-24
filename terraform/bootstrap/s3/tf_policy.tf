data "aws_iam_policy_document" "terraform_backend" {

  statement {
    sid    = "ListTerraformState"
    effect = "Allow"

    actions = [
      "s3:ListBucket"
    ]

    resources = [
      aws_s3_bucket.terraform_state.arn
    ]

    condition {
      test     = "StringLike"
      variable = "s3:prefix"

      values = [
        "terraform/infrastructure/terraform.tfstate",
        "terraform/infrastructure/terraform.tfstate.tflock"
      ]
    }
  }

  statement {
    sid    = "ManageTerraformState"
    effect = "Allow"

    actions = [
      "s3:GetObject",
      "s3:PutObject"
    ]

    resources = [
      "${aws_s3_bucket.terraform_state.arn}/terraform/infrastructure/terraform.tfstate"
    ]
  }

  statement {
    sid    = "ManageTerraformLock"
    effect = "Allow"

    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject"
    ]

    resources = [
      "${aws_s3_bucket.terraform_state.arn}/terraform/infrastructure/terraform.tfstate.tflock"
    ]
  }

  statement {
    sid    = "UseTerraformStateKey"
    effect = "Allow"

    actions = [
      "kms:Decrypt",
      "kms:Encrypt",
      "kms:GenerateDataKey",
      "kms:DescribeKey"
    ]

    resources = [
      aws_kms_key.terraform_state.arn
    ]
  }
}

resource "aws_iam_policy" "terraform_backend" {
  name        = "gitea-TerraformBackendAccess"
  description = "Access to the Terraform infrastructure state only"
  policy      = data.aws_iam_policy_document.terraform_backend.json
}