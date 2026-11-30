
output "public_ip" {
  description = "Application server public IPv4"
  value       = aws_instance.app.public_ip
}

output "private_ip" {
  description = "Application server private IPv4"
  value       = aws_instance.app.private_ip
}

output "instance_id" {
  description = "Application EC2 instance ID"
  value       = aws_instance.app.id
}
