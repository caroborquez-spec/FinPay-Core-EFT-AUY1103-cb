locals {
  # FIX (bug intencional 2): la AMI se resuelve con data.aws_ami, no con un id fijo
  ami_id = data.aws_ami.amazon_linux.id

  # Zonas de disponibilidad obtenidas en forma dinamica (data source).
  # slice() se acota con min() para no fallar si la region tiene menos de dos
  # zonas; el check "zonas_suficientes" de main.tf avisa si no se cumple.
  zonas = slice(
    data.aws_availability_zones.available.names,
    0,
    min(2, length(data.aws_availability_zones.available.names))
  )

  # Subredes calculadas con cidrsubnet a partir del CIDR de la VPC
  subredes = {
    for i, zona in local.zonas :
    zona => cidrsubnet(var.vpc_cidr, 8, i + 1)
  }

  # Perfiles por ambiente: tamano de instancia y monitoreo
  perfiles = {
    dev  = { instance_type = "t3.micro", habilitar_monitoreo = false }
    prod = { instance_type = "t3.small", habilitar_monitoreo = true }
  }
  perfil = lookup(local.perfiles, var.ambiente, local.perfiles["dev"])

  # Tamano de instancia: mapa por ambiente con respaldo en la variable
  tipo_instancia = lookup(var.instance_types, var.ambiente, var.instance_type)

  # Monitoreo efectivo: el flag global (var.habilitar_monitoreo) habilita la
  # opcion y el perfil del ambiente decide si se activa. asi dev no tiene
  # monitoreo y prod si, sin contradecir ninguna de las dos configuraciones.
  monitoreo_activo = var.habilitar_monitoreo && local.perfil.habilitar_monitoreo

  # Nombres normalizados: minusculas, guiones en vez de guiones bajos
  prefijo = lower(replace("${var.project_name}-${var.ambiente}-${var.student_initials}", "_", "-"))

  # Etiquetas comunes combinadas
  tags_comunes = merge(
    {
      Project     = var.project_name
      Environment = var.ambiente
      Owner       = var.student_initials
      ManagedBy   = "Terraform"
    },
    local.monitoreo_activo ? { Monitoreo = "activo" } : {}
  )

  # Definicion repetitiva de los security groups -> modulo local
  sg_reglas = {
    web_portal = {
      puerto      = var.puerto_web
      cidr        = var.cidr_web
      descripcion = "Acceso HTTP para portal de pagos FinPay"
    }
    api_gateway = {
      puerto      = var.puerto_api
      cidr        = var.cidr_api
      descripcion = "Acceso API interna de conciliacion FinPay"
    }
  }
}
