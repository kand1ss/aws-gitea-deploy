locals {
  gitea_role_name = "${local.name}-ec2"
  gitea_role_path = "/gitea/"
}

# Trust Policy
data "aws_iam_policy_document" "ec2_trust_assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

# IAM Role
resource "aws_iam_role" "gitea_ec2" {
  name               = local.gitea_role_name
  path               = local.gitea_role_path
  assume_role_policy = data.aws_iam_policy_document.ec2_trust_assume.json
}

# SSM Permissions
resource "aws_iam_role_policy_attachment" "ssm_core" {
  role       = aws_iam_role.gitea_ec2.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Instance Profile
resource "aws_iam_instance_profile" "gitea_ec2" {
  name = local.gitea_role_name
  path = local.gitea_role_path
  role = aws_iam_role.gitea_ec2.name
}