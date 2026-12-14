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

  # Subredes publicas calculadas con cidrsubnet a partir del CIDR de la VPC
  subredes = {
    for i, zona in local.zonas :
    zona => cidrsubnet(var.vpc_cidr, 8, i + 1)
  }

  # Subredes privadas (sin ruta a Internet): 10.10.10.0/24, 10.10.11.0/24
  # Ampliacion propia para el servicio interno de conciliacion.
  subredes_privadas = {
    for i, zona in local.zonas :
    zona => cidrsubnet(var.vpc_cidr, 8, 10 + i)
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

  # Cuenta actual como sufijo unico: los nombres de bucket S3 son globales en AWS
  cuenta_actual = data.aws_caller_identity.current.account_id

  # Nombre unico del bucket de comprobantes (minusculas, guiones, <= 63 caracteres)
  bucket_comprobantes = lower(format("%s-%s", local.prefijo, local.cuenta_actual))

  # Agente de CloudWatch solo cuando el monitoreo esta activo: el Log Group por
  # si solo es un destino; el envio de logs lo hace el agente en la instancia.
  # La plantilla usa templatefile() para inyectar el ambiente.
  user_data_monitoreo = local.monitoreo_activo ? templatefile(
    "${path.module}/scripts/user_data_monitoreo.sh.tpl",
    { ambiente = var.ambiente }
  ) : ""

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
