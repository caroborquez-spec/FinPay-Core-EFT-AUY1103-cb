output "sg_id" {
  description = "ID del security group"
  value       = aws_security_group.this.id
}

output "sg_name" {
  description = "Nombre del security group"
  value       = aws_security_group.this.name
}
