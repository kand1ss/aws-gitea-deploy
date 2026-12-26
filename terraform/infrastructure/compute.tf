data "aws_ssm_parameter" "ubuntu_2604" {
  name = "/aws/service/canonical/ubuntu/server/26.04/stable/current/amd64/hvm/ebs-gp3/ami-id"
}

resource "aws_instance" "gitea" {
  ami           = data.aws_ssm_parameter.ubuntu_2604.value
  instance_type = var.instance_type

  ebs_optimized = true
  monitoring    = true

  iam_instance_profile = aws_iam_instance_profile.gitea_ec2.name

  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.gitea_ec2.id]

  # checkov:skip=CKV_AWS_88:Temporary architecture decision. EC2 will move to a private subnet behind an ALB in the next infrastructure iteration.
  associate_public_ip_address = true

  user_data = <<-EOF
    #!/bin/bash
    set -euxo pipefail

    snap install amazon-ssm-agent --classic
    snap start amazon-ssm-agent

    sudo apt update
    sudo apt install -y acl
  EOF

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