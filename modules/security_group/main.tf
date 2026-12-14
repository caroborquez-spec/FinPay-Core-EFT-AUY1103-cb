###############################################################################
# Modulo local de Security Group reutilizable (Item II)
# Reemplaza los bloques repetitivos sg_web_portal y sg_api_gateway.
###############################################################################

resource "aws_security_group" "this" {
  name        = var.nombre
  description = var.descripcion
  vpc_id      = var.vpc_id

  dynamic "ingress" {
    for_each = [var.puerto]
    content {
      description = "Puerto autorizado"
      from_port   = ingress.value
      to_port     = ingress.value
      protocol    = "tcp"
      cidr_blocks = [var.cidr]
    }
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.tags, { Name = var.nombre })
}
