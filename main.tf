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

# ----------------------------------------------------------------------------
# Subredes privadas y su tabla de rutas sin salida a Internet.
# Ampliacion propia (no forma parte del caso original) para alojar la API
# interna de conciliacion en una subred realmente privada.
# ----------------------------------------------------------------------------

resource "aws_subnet" "private" {
  for_each = local.subredes_privadas

  vpc_id                  = aws_vpc.main.id
  cidr_block              = each.value
  availability_zone       = each.key
  map_public_ip_on_launch = false

  tags = merge(local.tags_comunes, { Name = format("%s-private-%s", local.prefijo, each.key) })
}

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.main.id

  tags = merge(local.tags_comunes, { Name = format("%s-rt-private", local.prefijo) })
}

resource "aws_route_table_association" "private" {
  for_each = aws_subnet.private

  subnet_id      = each.value.id
  route_table_id = aws_route_table.private.id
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
  iam_instance_profile   = local.monitoreo_activo ? aws_iam_instance_profile.cw[0].name : null

  tags = merge(local.tags_comunes, { Name = format("%s-app", local.prefijo) })
}

# ==============================================================================
# API interna de conciliacion (ampliacion propia, no viene en el caso original)
# Usa el SG api_gateway (puerto 8080, solo 10.0.0.0/8) y vive en una subred
# privada: no tiene IP publica ni ruta a Internet. Al no haber NAT, se le
# retira el user_data del agente de CloudWatch (no podria instalarlo).
# ==============================================================================

resource "aws_instance" "api" {
  ami                    = local.ami_id
  instance_type          = local.tipo_instancia
  subnet_id              = aws_subnet.private[local.zonas[length(local.zonas) - 1]].id
  vpc_security_group_ids = [module.security_group["api_gateway"].sg_id]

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

# ----------------------------------------------------------------------------
# Permisos minimos para que la instancia envie logs a CloudWatch Logs
# (rol + instance profile solo si el monitoreo esta activo)
# ----------------------------------------------------------------------------

data "aws_iam_policy_document" "cw_assume" {
  count = local.monitoreo_activo ? 1 : 0

  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "cw" {
  count = local.monitoreo_activo ? 1 : 0

  name               = format("%s-cw-role", local.prefijo)
  assume_role_policy = data.aws_iam_policy_document.cw_assume[0].json

  tags = merge(local.tags_comunes, { Name = format("%s-cw-role", local.prefijo) })
}

resource "aws_iam_role_policy" "cw" {
  count = local.monitoreo_activo ? 1 : 0

  name = format("%s-cw-logs", local.prefijo)
  role = aws_iam_role.cw[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = [format("%s:*", aws_cloudwatch_log_group.finpay[0].arn)]
      }
    ]
  })
}

resource "aws_iam_instance_profile" "cw" {
  count = local.monitoreo_activo ? 1 : 0

  name = format("%s-cw-profile", local.prefijo)
  role = aws_iam_role.cw[0].name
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
