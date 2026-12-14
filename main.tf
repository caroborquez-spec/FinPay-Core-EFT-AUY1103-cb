# ==============================================================================
# Red Base (VPC y Subredes)
# ==============================================================================

resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "finpay-core-vpc-cb"
  }
}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "finpay-core-igw-cb"
  }
}

resource "aws_subnet" "public_a" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.10.1.0/24"
  map_public_ip_on_launch = true
  # TODO (IL3.1 / I5.2): Usa data.aws_availability_zones y element() o cidrsubnet()

  tags = {
    Name = "finpay-core-public-a-cb"
  }
}

# ==============================================================================
# Security Groups Repetitivos (Candidato a Refactorización en Ítem II)
# TODO (Ítem II): Extrae estos dos bloques repetitivos a ./modules/security_group
# ==============================================================================

resource "aws_security_group" "sg_web_portal" {
  name        = "finpay-core-sg_web_portal-cb"
  description = "Acceso HTTP para portal de pagos FinPay"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "Puerto principal"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "finpay-core-sg_web_portal-cb"
  }
}

resource "aws_security_group" "sg_api_gateway" {
  name        = "finpay-core-sg_api_gateway-cb"
  description = "Acceso API interna de conciliación FinPay"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "Puerto secundario"
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/8"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "finpay-core-sg_api_gateway-cb"
  }
}

# ==============================================================================
# Instancia Principal
# BUG INTENCIONAL: Reemplaza la AMI hardcodeada por data.aws_ami.amazon_linux.id
# ==============================================================================

resource "aws_instance" "app" {
  ami                    = "ami-00000000invalid"
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public_a.id
  vpc_security_group_ids = [aws_security_group.sg_web_portal.id]

  tags = {
    Name = "finpay-web-cb"
  }
}

# ==============================================================================
# Almacenamiento y Recursos Adicionales
# ==============================================================================

# TODO (IL3.1): Completa este recurso S3 o reemplázalo por el módulo público terraform-aws-modules/s3-bucket/aws
# BUG INTENCIONAL 1: El nombre del bucket contiene mayúsculas y guiones bajos (no permitido en S3).
# BUG INTENCIONAL 2: El argumento 'acl' está deprecado en versiones recientes del provider AWS v5+.
resource "aws_s3_bucket" "comprobantes" {
  bucket = "FinPay_Comprobantes_Bucket"
  acl    = "private"

  tags = {
    Name = "FinPay Comprobantes"
  }
}


# ==============================================================================
# TODO (IL4.1): Integra aquí el módulo público terraform-aws-modules/s3-bucket/aws
# ==============================================================================
