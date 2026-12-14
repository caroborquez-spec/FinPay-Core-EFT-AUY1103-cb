# ==============================================================================
# Red base (VPC, subredes, ruta a Internet) - Zonas y CIDR dinamicos
# ==============================================================================

resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = merge(local.tags_comunes, { Name = format("%s-vpc", local.prefijo) })
}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id

  tags = merge(local.tags_comunes, { Name = format("%s-igw", local.prefijo) })
}

resource "aws_subnet" "public" {
  for_each = local.subredes

  vpc_id                  = aws_vpc.main.id
  cidr_block              = each.value
  availability_zone       = each.key
  map_public_ip_on_launch = true

  tags = merge(local.tags_comunes, { Name = format("%s-public-%s", local.prefijo, each.key) })
}

# ----------------------------------------------------------------------------
# Conectividad publica: tabla de rutas con salida a Internet por el IGW,
# asociada a cada subred publica.
# ----------------------------------------------------------------------------

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = merge(local.tags_comunes, { Name = format("%s-rt-public", local.prefijo) })
}

resource "aws_route_table_association" "public" {
  for_each = aws_subnet.public

  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

# Comprobacion previa: se requieren al menos dos zonas de disponibilidad
check "zonas_suficientes" {
  assert {
    condition     = length(data.aws_availability_zones.available.names) >= 2
    error_message = "Se requieren al menos dos zonas de disponibilidad disponibles en la region."
  }
}

# ==============================================================================
# Security Groups: un solo modulo local reutilizable (Item II)
# ==============================================================================

module "security_group" {
  source   = "./modules/security_group"
  for_each = local.sg_reglas

  nombre      = format("%s-sg-%s", local.prefijo, each.key)
  descripcion = each.value.descripcion
  vpc_id      = aws_vpc.main.id
  puerto      = each.value.puerto
  cidr        = each.value.cidr
  tags        = local.tags_comunes
}

# ==============================================================================
# Portal de pagos: instancia principal con el SG web_portal (puerto 80)
# ==============================================================================

resource "aws_instance" "app" {
  ami                    = local.ami_id
  instance_type          = local.tipo_instancia
  subnet_id              = aws_subnet.public[local.zonas[0]].id
  vpc_security_group_ids = [module.security_group["web_portal"].sg_id]
  user_data              = local.user_data_monitoreo

  tags = merge(local.tags_comunes, { Name = format("%s-app", local.prefijo) })
}

# ==============================================================================
# API interna de conciliacion: usa el SG api_gateway (puerto 8080, solo 10.0.0.0/8)
# Sin IP publica: es un servicio interno que solo ve la red de FinPay.
# ==============================================================================

resource "aws_instance" "api" {
  ami                         = local.ami_id
  instance_type               = local.tipo_instancia
  subnet_id                   = aws_subnet.public[local.zonas[1]].id
  vpc_security_group_ids      = [module.security_group["api_gateway"].sg_id]
  associate_public_ip_address = false
  user_data                   = local.user_data_monitoreo

  tags = merge(local.tags_comunes, { Name = format("%s-api", local.prefijo) })
}

# ==============================================================================
# Monitoreo: feature flag global + perfil del ambiente (local.monitoreo_activo)
# ==============================================================================

resource "aws_cloudwatch_log_group" "finpay" {
  count = local.monitoreo_activo ? 1 : 0

  name              = format("/aws/finpay-core/%s", var.ambiente)
  retention_in_days = 14

  tags = merge(local.tags_comunes, { Name = format("%s-logs", local.prefijo) })
}

# ----------------------------------------------------------------------------
# Alarma de CPU sobre una metrica nativa de EC2 (no requiere agente)
# ----------------------------------------------------------------------------

resource "aws_cloudwatch_metric_alarm" "cpu_app" {
  count = local.monitoreo_activo ? 1 : 0

  alarm_name          = format("%s-cpu-alta", local.prefijo)
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 300
  statistic           = "Average"
  threshold           = 80
  alarm_description   = "CPU promedio sobre 80% en la instancia del portal FinPay Core"

  dimensions = {
    InstanceId = aws_instance.app.id
  }

  tags = local.tags_comunes
}

# ==============================================================================
# Bucket de comprobantes tributarios: modulo del registro publico (IL4.1)
#   terraform-aws-modules/s3-bucket/aws
# Version fijada 4.11.0: versionamiento, cifrado AES256 y bloqueo publico.
# ==============================================================================

module "comprobantes" {
  source  = "terraform-aws-modules/s3-bucket/aws"
  version = "4.11.0"

  bucket        = local.bucket_comprobantes
  force_destroy = true

  versioning = {
    enabled = var.habilitar_backup
  }

  server_side_encryption_configuration = {
    rule = {
      apply_server_side_encryption_by_default = {
        sse_algorithm = "AES256"
      }
    }
  }

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true

  tags = local.tags_comunes
}
