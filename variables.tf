variable "region" {
  description = "Region de AWS donde se despliega la infraestructura"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Nombre del proyecto"
  type        = string
  default     = "finpay-core"
}

variable "student_initials" {
  description = "Iniciales del estudiante para nomenclatura unica"
  type        = string
  default     = "cb"
}

variable "ambiente" {
  description = "Ambiente de despliegue (dev o prod)"
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "prod"], var.ambiente)
    error_message = "El ambiente debe ser dev o prod."
  }
}

variable "vpc_cidr" {
  description = "Bloque CIDR principal de la VPC"
  type        = string
  default     = "10.10.0.0/16"
}

variable "instance_type" {
  description = "Tipo de instancia EC2 de respaldo si el ambiente no esta en el mapa"
  type        = string
  default     = "t3.micro"
}

# ---------------------------------------------------------------------------
# Parametrizacion de politicas de seguridad (Item II)
# ---------------------------------------------------------------------------
variable "puerto_web" {
  description = "Puerto del portal de pagos"
  type        = number
  default     = 80
}

variable "puerto_api" {
  description = "Puerto de la API interna de conciliacion"
  type        = number
  default     = 8080
}

variable "cidr_web" {
  description = "CIDR autorizado al portal de pagos"
  type        = string
  default     = "0.0.0.0/0"
}

variable "cidr_api" {
  description = "CIDR autorizado a la API interna (debe ser privado, nunca 0.0.0.0/0)"
  type        = string
  default     = "10.0.0.0/8"

  validation {
    condition     = var.cidr_api != "0.0.0.0/0"
    error_message = "La API interna no puede quedar abierta a 0.0.0.0/0; use un rango privado como 10.0.0.0/8."
  }
}

# ---------------------------------------------------------------------------
# Feature flags y mapa de tamanos por ambiente (Item II)
# ---------------------------------------------------------------------------
variable "instance_types" {
  description = "Tamano de instancia por ambiente"
  type        = map(string)
  default = {
    dev  = "t3.micro"
    prod = "t3.small"
  }
}

variable "habilitar_backup" {
  description = "Activa el versionamiento del bucket de comprobantes"
  type        = bool
  default     = true
}

variable "habilitar_monitoreo" {
  description = "Permite el monitoreo. Solo se activa si el perfil del ambiente (prod) tambien lo tiene habilitado"
  type        = bool
  default     = true
}
