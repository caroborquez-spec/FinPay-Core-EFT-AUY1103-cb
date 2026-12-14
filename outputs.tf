output "vpc_id" {
  description = "ID de la VPC principal"
  value       = aws_vpc.main.id
}

# BUG INTENCIONAL: El recurso se llama aws_instance.app, no web_server
output "app_public_ip" {
  description = "IP pública de la instancia principal"
  value       = aws_instance.web_server.public_ip
}
