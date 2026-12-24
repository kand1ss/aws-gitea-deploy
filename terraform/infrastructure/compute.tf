resource "aws_security_group" "gitea_ec2" {
  name_prefix = "${local.name}-ec2"
  description = "Gitea EC2 instance security group"
  vpc_id      = aws_vpc.main.id
  lifecycle { create_before_destroy = true }
}

resource "aws_vpc_security_group_egress_rule" "https_egress" {
  security_group_id = aws_security_group.gitea_ec2.id
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_egress_rule" "http_egress" {
  security_group_id = aws_security_group.gitea_ec2.id
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_ingress_rule" "http_ingress" {
  count             = var.http_ingress_cidr == null ? 0 : 1
  security_group_id = aws_security_group.gitea_ec2.id
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = var.http_ingress_cidr
}

data "aws_ssm_parameter" "ubuntu_2604" {
  name = "/aws/service/canonical/ubuntu/server/26.04/stable/current/amd64/hvm/ebs-gp3/ami-id"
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
  name                 = "${local.name}-ec2"
  path                 = "/gitea/"
  assume_role_policy   = data.aws_iam_policy_document.ec2_trust_assume.json
  permissions_boundary = local.boundary_arn
}

# SSM Permissions
resource "aws_iam_role_policy_attachment" "ssm_core" {
  role       = aws_iam_role.gitea_ec2.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Instance Profile
resource "aws_iam_instance_profile" "gitea_ec2" {
  name = "${local.name}-ec2"
  path = "/gitea/"
  role = aws_iam_role.gitea_ec2.name
}

resource "aws_instance" "gitea" {
  ami           = data.aws_ssm_parameter.ubuntu_2604.value
  instance_type = var.instance_type

  iam_instance_profile = aws_iam_instance_profile.gitea_ec2.name

  subnet_id                   = aws_subnet.public.id
  vpc_security_group_ids      = [aws_security_group.gitea_ec2.id]
  associate_public_ip_address = true

  metadata_options {
    http_tokens                 = "required" # IMDSv2
    http_put_response_hop_limit = 1
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 8
    encrypted   = true
  }

  tags = {
    Name                   = "${local.name}-ec2"
    AnsibleRoleApplication = "true"
    AnsibleRoleDatabase    = "true"
    DatabaseWriteEndpoint  = "true"
  }

  lifecycle {
    ignore_changes = [ami]
  }
}