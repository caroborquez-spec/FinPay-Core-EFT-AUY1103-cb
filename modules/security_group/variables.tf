variable "nombre" {
  description = "Nombre del security group"
  type        = string
}

variable "descripcion" {
  description = "Descripcion del proposito del grupo"
  type        = string
}

variable "vpc_id" {
  description = "VPC donde se crea el grupo"
  type        = string
}

variable "puerto" {
  description = "Puerto de entrada permitido"
  type        = number
}

variable "cidr" {
  description = "CIDR autorizado para el puerto"
  type        = string
}

variable "tags" {
  description = "Etiquetas comunes"
  type        = map(string)
  default     = {}
}
