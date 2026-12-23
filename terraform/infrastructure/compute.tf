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

data "http" "my_ip" {
  url = "https://checkip.amazonaws.com"
}

resource "aws_vpc_security_group_ingress_rule" "http_ingress" {
  count             = var.http_ingress_cidr == null ? 0 : 1
  security_group_id = aws_security_group.gitea_ec2.id
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = var.http_ingress_cidr
}

resource "aws_vpc_security_group_ingress_rule" "ssh_ingress" {
  security_group_id = aws_security_group.gitea_ec2.id

  description = "SSH access from my public IP"

  ip_protocol = "tcp"
  from_port   = 22
  to_port     = 22

  cidr_ipv4 = "${trimspace(data.http.my_ip.response_body)}/32"
}

data "aws_ssm_parameter" "ubuntu_2604" {
  name = "/aws/service/canonical/ubuntu/server/26.04/stable/current/amd64/hvm/ebs-gp3/ami-id"
}

resource "aws_key_pair" "gitea" {
  key_name   = "${local.name}-key"
  public_key = file(pathexpand("~/.ssh/id_ed25519.pub"))

  tags = {
    Name = "${local.name}-key"
  }
}

resource "aws_instance" "gitea" {
  ami                         = data.aws_ssm_parameter.ubuntu_2604.value
  instance_type               = var.instance_type

  key_name = aws_key_pair.gitea.key_name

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
    Name = "${local.name}-ec2"
    AnsibleRoleApplication = "true"
    AnsibleRoleDatabase = "true"
    DatabaseWriteEndpoint = "true"
  }

  lifecycle {
    ignore_changes = [ami]
  }
}