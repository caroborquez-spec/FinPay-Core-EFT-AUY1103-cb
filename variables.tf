variable "region" {
  description = "Región de AWS donde se desplegará la infraestructura"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Nombre del proyecto"
  type        = string
  default     = "finpay-core"
}

variable "student_initials" {
  description = "Iniciales del estudiante para nomenclatura única"
  type        = string
  default     = "cb"
}

variable "ambiente" {
  description = "Ambiente de despliegue (dev o prod)"
  type        = string
  default     = "dev"
}

variable "vpc_cidr" {
  description = "Bloque CIDR principal de la VPC"
  type        = string
  default     = "10.10.0.0/16"
}

variable "instance_type" {
  description = "Tipo de instancia EC2 (parametrizar con mapa/condicional por ambiente en Ítem II)"
  type        = string
  default     = "t3.micro"
}

# TODO (Ítem II): Agrega variables para parametrizar políticas de seguridad (ej. CIDRs permitidos, puertos)
# y feature flags booleanos (ej. habilitar_monitoreo, habilitar_backup).
