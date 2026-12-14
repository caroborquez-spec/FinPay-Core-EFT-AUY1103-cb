output "vpc_id" {
  description = "ID de la VPC principal"
  value       = aws_vpc.main.id
}

output "app_public_ip" {
  description = "IP publica de la instancia principal"
  value       = aws_instance.app.public_ip
}

output "bucket_comprobantes" {
  description = "Nombre del bucket de comprobantes tributarios"
  value       = module.comprobantes.s3_bucket_id
}

output "security_groups" {
  description = "IDs de los security groups creados por el modulo local"
  value       = { for k, m in module.security_group : k => m.sg_id }
}

output "subredes" {
  description = "Subredes calculadas con cidrsubnet por zona de disponibilidad"
  value       = aws_subnet.public
}

output "resumen" {
  description = "Resumen del despliegue"
  value = {
    proyecto  = var.project_name
    ambiente  = var.ambiente
    tipo      = local.tipo_instancia
    owner     = var.student_initials
    monitoreo = var.habilitar_monitoreo
  }
}
