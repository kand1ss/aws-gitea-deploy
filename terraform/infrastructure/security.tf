resource "aws_security_group" "gitea_ec2" {
  name_prefix = "${local.name}-ec2"
  description = "Security group controlling network traffic for the Gitea EC2 instance."
  vpc_id      = aws_vpc.main.id
  lifecycle { create_before_destroy = true }
}

resource "aws_vpc_security_group_ingress_rule" "http_ingress" {
  count             = var.http_ingress_cidr == null ? 0 : 1
  security_group_id = aws_security_group.gitea_ec2.id

  description = "Allow inbound HTTP traffic from the configured CIDR range."

  ip_protocol = "tcp"
  from_port   = 80
  to_port     = 80
  cidr_ipv4   = var.http_ingress_cidr
}

resource "aws_vpc_security_group_egress_rule" "https_egress" {
  security_group_id = aws_security_group.gitea_ec2.id

  description = "Allow outbound HTTPS traffic to external IPv4 destinations."

  ip_protocol = "tcp"
  from_port   = 443
  to_port     = 443
  cidr_ipv4   = "0.0.0.0/0"
}

resource "aws_vpc_security_group_egress_rule" "http_egress" {
  security_group_id = aws_security_group.gitea_ec2.id

  description = "Allow outbound HTTP traffic to external IPv4 destinations."

  ip_protocol = "tcp"
  from_port   = 80
  to_port     = 80
  cidr_ipv4   = "0.0.0.0/0"
}
