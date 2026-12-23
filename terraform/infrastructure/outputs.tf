output "instance_id" {
  description = "Gitea EC2 instance ID"
  value       = aws_instance.gitea.id
}

output "public_ip" {
  description = "Gitea EC2 public IPv4 address"
  value       = aws_instance.gitea.public_ip
}