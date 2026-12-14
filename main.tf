# ==============================================================================
# Red base (VPC y subredes) - Zonas y CIDR obtenidos dinamicamente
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
# Instancia principal (AMI resuelta por data source)
# ==============================================================================

resource "aws_instance" "app" {
  ami                    = local.ami_id
  instance_type          = local.tipo_instancia
  subnet_id              = aws_subnet.public[local.zonas[0]].id
  vpc_security_group_ids = [module.security_group["web_portal"].sg_id]

  tags = merge(local.tags_comunes, { Name = format("%s-app", local.prefijo) })
}

# ==============================================================================
# Monitoreo opcional (feature flag)
# ==============================================================================

resource "aws_cloudwatch_log_group" "finpay" {
  count = var.habilitar_monitoreo ? 1 : 0

  name              = format("/aws/finpay-core/%s", var.ambiente)
  retention_in_days = 14

  tags = merge(local.tags_comunes, { Name = format("%s-logs", local.prefijo) })
}

# ==============================================================================
# Bucket de comprobantes tributarios: modulo del registro publico (IL4.1)
#   terraform-aws-modules/s3-bucket/aws
# Versionamiento y cifrado AES256 activados.
# ==============================================================================

module "comprobantes" {
  source  = "terraform-aws-modules/s3-bucket/aws"
  version = "~> 4.1"

  bucket        = local.prefijo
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
