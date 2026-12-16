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
    monitoreo = local.monitoreo_activo
  }
}

output "api_private_ip" {
  description = "IP privada de la instancia de la API interna de conciliacion"
  value       = aws_instance.api.private_ip
}

output "route_table_public" {
  description = "ID de la tabla de rutas publica (0.0.0.0/0 -> Internet Gateway)"
  value       = aws_route_table.public.id
}

output "monitoreo_activo" {
  description = "Indica si el monitoreo quedo activo en este ambiente"
  value       = local.monitoreo_activo
}

output "alarma_cpu" {
  description = "Nombre de la alarma de CPU creada cuando el monitoreo esta activo (vacio en dev)"
  value       = try(aws_cloudwatch_metric_alarm.cpu_app[0].alarm_name, "")
}

output "subredes_privadas" {
  description = "CIDR de las subredes privadas creadas para la API interna"
  value       = { for k, s in aws_subnet.private : k => s.cidr_block }
}

output "cw_role_arn" {
  description = "ARN del rol de instancia que envia logs a CloudWatch (vacio en dev)"
  value       = try(aws_iam_role.cw[0].arn, "")
}
