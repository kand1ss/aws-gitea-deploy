data "aws_caller_identity" "current" {}

data "aws_iam_policy_document" "ansible_ssm_kms" {
  statement {
    sid    = "EnableIAMUserPermissions"
    effect = "Allow"

    principals {
      type = "AWS"
      identifiers = [
        "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
      ]
    }

    actions   = ["kms:*"]
    resources = ["*"]
  }
}

resource "aws_kms_key" "ansible_ssm" {
  description             = "Encryption key for Ansible SSM transfers"
  enable_key_rotation     = true
  deletion_window_in_days = 30
  policy                  = data.aws_iam_policy_document.ansible_ssm_kms.json

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_kms_alias" "ansible_ssm" {
  name          = "alias/gitea-ansible-ssm"
  target_key_id = aws_kms_key.ansible_ssm.key_id
}

# checkov:skip=CKV2_AWS_62:This bucket stores temporary Ansible SSM transfer files and has no event-driven consumers.
# checkov:skip=CKV_AWS_21:Versioning is unnecessary for temporary SSM transfer files; lifecycle expiration is configured.
# checkov:skip=CKV_AWS_18:Access logging is deferred because this bucket stores temporary, reproducible transfer files.
# checkov:skip=CKV_AWS_144:Cross-region replication is unnecessary for temporary transfer files that can be regenerated.
resource "aws_s3_bucket" "ansible_ssm" {
  bucket = "gitea-ansible-ssm-${var.random_suffix}"

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "ansible_ssm" {
  bucket = aws_s3_bucket.ansible_ssm.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.ansible_ssm.arn
    }

    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_public_access_block" "ansible_ssm" {
  bucket = aws_s3_bucket.ansible_ssm.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "ansible_ssm" {
  bucket = aws_s3_bucket.ansible_ssm.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "ansible_ssm" {
  bucket = aws_s3_bucket.ansible_ssm.id

  rule {
    id     = "expire-temporary-files"
    status = "Enabled"

    filter {
      prefix = ""
    }

    expiration {
      days = 1
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 1
    }
  }
}

data "aws_iam_policy_document" "ansible_ssm_bucket" {
  statement {
    sid    = "DenyInsecureTransport"
    effect = "Deny"

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    actions = ["s3:*"]

    resources = [
      aws_s3_bucket.ansible_ssm.arn,
      "${aws_s3_bucket.ansible_ssm.arn}/*"
    ]

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

resource "aws_s3_bucket_policy" "ansible_ssm" {
  bucket = aws_s3_bucket.ansible_ssm.id
  policy = data.aws_iam_policy_document.ansible_ssm_bucket.json
}