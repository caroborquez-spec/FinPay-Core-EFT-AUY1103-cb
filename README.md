# Examen Final Transversal (EFT) — Caso 01: FinPay Core

- **Estudiante asignado(a):** Carolina Borquez (`cb`)
- **Asignatura:** AUY1103 — Infraestructura como Código I (Duoc UC)
- **Dominio del proyecto:** Plataforma de pagos digitales y conciliación bancaria
- **Región AWS base:** `us-east-1`

---

## 🎯 Objetivo del Caso

Recibes el código base de infraestructura de **FinPay Core** en un estado **parcial y con errores intencionales**. Deberás completar, depurar, modularizar y mejorar el proyecto siguiendo las instrucciones de la **Evaluación Final Transversal (`EFT225_AUY1103_Estudiante.pdf`)**.

---

## 🐛 Ítem I — Tareas de Depuración, Backend, Data Sources y Módulos

1. **Depuración (IL3.3):**
   Al ejecutar `terraform validate` y `terraform plan`, encontrarás errores intencionales que debes diagnosticar y corregir:
   - En `main.tf`, el bucket `aws_s3_bucket.comprobantes` tiene un nombre inválido en S3 (mayúsculas y `_`) y usa el argumento deprecado `acl`.
   - En `main.tf`, la instancia `aws_instance.app` tiene una `ami` fija (`ami-00000000invalid`) en lugar de usar el `data "aws_ami"` de `data.tf`.
   - En `outputs.tf`, se referencia `aws_instance.web_server.public_ip`, pero el recurso se llama `aws_instance.app`.

2. **Backend Remoto y Manejo de Estado (IL2.3):**
   - Revisa `backend.tf`, crea un bucket S3 para el estado remoto (o utiliza el proporcionado en tu cuenta AWS) y **activa el bloque `backend "s3"`**.
   - Ejecuta `terraform init -migrate-state` y verifica la integridad del estado.
   - Simula o resuelve una discrepancia de estado (drift) usando `terraform plan` / `terraform refresh` / `terraform apply` o `terraform state`.

3. **Data Sources y Recursos (IL3.1):**
   - Completa `data.tf` agregando `data "aws_ami"` (Amazon Linux 2023 o Ubuntu) y `data "aws_availability_zones"`, y utilízalos en `main.tf` en reemplazo de valores fijos.
   - Completa los recursos faltantes o `TODO` indicados en `main.tf`.

4. **Módulo del Registro Público (IL4.1):**
   - Selecciona e integra el módulo público **`terraform-aws-modules/s3-bucket/aws`** desde `registry.terraform.io` para gestionar el bucket S3 de comprobantes tributarios con versionamiento y cifrado.

---

## 🔧 Ítem II — Funciones Internas, Condicionales y Refactorización

1. **Funciones Internas y Condicionales (I5.2):**
   - Aplica **al menos dos funciones internas** de Terraform (`lower()`, `format()`, `join()`, `merge()`, `lookup()`, `cidrsubnet()`, `element()`, etc.) para normalizar nombres, construir etiquetas o calcular subredes.
   - Agrega una variable `ambiente` (`"dev"` / `"prod"`) y aplica **expresiones condicionales** (ej. tamaño de instancia dinámico según ambiente, o feature flag `count = var.habilitar_... ? 1 : 0`).

2. **Mejora y Refactorización (Ítem II):**
   - Parametriza valores fijos como el tamaño de las instancias, la región de despliegue y las políticas de seguridad.
   - **Refactoriza los Security Groups repetitivos** (`sg_web_portal` y `sg_api_gateway`) en un **módulo local reutilizable** en `./modules/security_group`.
   - Asegúrate de que todos los recursos incluyan tus iniciales (`cb`) en su nombre o etiqueta `Name`.

---

## ✅ Comandos de Verificación Esperados

```bash
terraform fmt -check
terraform init
terraform validate
terraform plan -var="ambiente=dev"
terraform plan -var="ambiente=prod"
```

---

## ⚙️ Requisitos de ejecución

| Herramienta | Versión mínima | Motivo |
|---|---|---|
| Terraform | **>= 1.10.0** | `use_lockfile = true` del backend S3 (Terraform 1.10+) |
| AWS CLI | v2 | Crear el bucket del estado y verificar recursos |
| AWS Academy | credenciales vigentes | El despliegue real está pendiente (ver abajo) |

Instalación de Terraform en la instancia Ubuntu:

```bash
curl -sL https://releases.hashicorp.com/terraform/1.17.1/terraform_1.17.1_linux_amd64.zip -o tf.zip
unzip tf.zip && sudo mv terraform /usr/local/bin/
terraform version   # debe mostrar 1.10.0 o superior
```

`providers.tf` exige `required_version = ">= 1.10.0"` justamente por `use_lockfile`.

## 🧩 Ampliaciones propias sobre el caso original

El caso original del docente define **una** instancia EC2 (`aws_instance.app`), una VPC con **una** subred pública y **sin** tabla de rutas. Lo siguiente es ampliación de este trabajo, no del código del profesor:

- **Segunda instancia `aws_instance.api`**: servicio interno de conciliación; da uso al Security Group `api_gateway` que el caso dejaba sin utilizar.
- **Subredes privadas `aws_subnet.private`** (`10.10.10.0/24`, `10.10.11.0/24`) con su tabla de rutas privada (sin ruta a Internet), creadas para que la API quede realmente aislada.
- **Tabla de rutas pública** con `0.0.0.0/0` al Internet Gateway, necesaria para la conectividad del portal.
- **Alarma de CPU y agente de CloudWatch** (monitoreo).
- **Sufijo de cuenta** en los nombres de bucket para unicidad global.

## ⚠️ Estado de la ejecución en AWS: PENDIENTE

El código fue validado (`terraform fmt -check` sin diferencias, `terraform validate` -> Success) pero **no hay evidencias de despliegue real**: las credenciales de AWS Academy estaban caducadas al cerrar (`ExpiredToken`) y tampoco se pudo ejecutar `terraform init -reconfigure` contra el backend S3. No hay capturas ni resultados simulados.

Pendiente para cuando haya credenciales vigentes (todo automatizado en `scripts/ejecucion_aws.sh`):

1. Crear el bucket del estado con sufijo de cuenta y activar versionamiento y cifrado.
2. `terraform init -migrate-state -backend-config="bucket=tfstate-finpay-core-cb-<account_id>"`.
3. `terraform plan -var="ambiente=dev"` y `-var="ambiente=prod"`.
4. `terraform apply` del plan aprobado.
5. Verificación de recursos: `state list`, `output`, `describe-*` y versionamiento del bucket de comprobantes.
6. Prueba de drift: cambiar una etiqueta fuera de Terraform, ver el plan detectarlo y corregirlo con `apply`.
7. `terraform destroy` al finalizar.

---

## 🚀 Cómo ejecutar el proyecto corregido

```bash
# 1. Credenciales del laboratorio
export AWS_ACCESS_KEY_ID=...
export AWS_SECRET_ACCESS_KEY=...
export AWS_SESSION_TOKEN=...
export AWS_DEFAULT_REGION=us-east-1

# 2. Bucket del estado remoto (una sola vez)
aws s3api create-bucket --bucket tfstate-finpay-core-cb --region us-east-1
aws s3api put-bucket-versioning --bucket tfstate-finpay-core-cb --versioning-configuration Status=Enabled

# 3. Inicializar con el backend S3
terraform init -migrate-state

# 4. Variables
cp terraform.tfvars.example terraform.tfvars   # editar si se requiere

# 5. Validar y planificar
terraform fmt -check
terraform validate
terraform plan -var="ambiente=dev" -out=dev.tfplan
terraform plan -var="ambiente=prod"

# 6. Aplicar
terraform apply dev.tfplan

# 7. Verificar estado e integridad
terraform state list
terraform output
```

---

## 🔧 Correcciones aplicadas sobre el caso original

| Bug intencional / TODO | Corrección |
|---|---|
| Bucket `FinPay_Comprobantes_Bucket` (mayúsculas y `_`) + `acl` deprecado | Reemplazado por el módulo `terraform-aws-modules/s3-bucket/aws` **v4.11.0** (versión fijada en `main.tf`) con versionamiento, cifrado AES256 y bloqueo de acceso público |
| AMI fija `ami-00000000invalid` | `data.aws_ami.amazon_linux.id` vía `locals.ami_id` |
| Output `aws_instance.web_server` inexistente | `aws_instance.app.public_ip` |
| `data.tf` comentado | `aws_availability_zones` + `aws_ami` completados y usados |
| `backend.tf` comentado | Backend S3 activo (`tfstate-finpay-core-cb`, `encrypt`, `use_lockfile`) |
| Security Groups repetidos | Módulo local `./modules/security_group` con `for_each` |
| Conectividad pública incompleta | Tabla de rutas `aws_route_table.public` con ruta `0.0.0.0/0` al IGW y asociación a cada subred (`aws_route_table_association.public`) |
| `api_gateway` sin uso | Segunda instancia `aws_instance.api` (ampliación propia) en una **subred privada**, con el SG `api_gateway` (8080, solo 10.0.0.0/8) y sin IP pública: es el servicio interno de conciliación |
| Monitoreo incoherente entre locals y main | `local.monitoreo_activo = var.habilitar_monitoreo && local.perfil.habilitar_monitoreo`: el flag global permite, el perfil del ambiente decide (dev: no, prod: sí) |
| `slice()` sin protección | `slice(..., 0, min(2, length(...)))` más el `check "zonas_suficientes"` para avisar si la región tiene menos de dos zonas |
| TODO de variables | `puerto_web`, `puerto_api`, `cidr_web`, `cidr_api`, `instance_types`, `habilitar_backup`, `habilitar_monitoreo` |
| Bucket de comprobantes con nombre global | `bucket = local.bucket_comprobantes` = `finpay-core-<ambiente>-cb-<account_id>` (sufijo de la cuenta) |
| Bucket del estado con nombre global | por defecto `tfstate-finpay-core-cb`; si está tomado, `tfstate-finpay-core-cb-<account_id>` vía `-backend-config` (documentado en `backend.tf`) |
| Monitoreo sin recolección real | el Log Group solo es el destino: se agrega `user_data` que instala y configura el agente de CloudWatch cuando el monitoreo está activo, y una alarma de CPU sobre la métrica nativa `CPUUtilization` |
| API interna expuesta | La instancia API vive en una subred privada nueva (sin ruta a Internet, sin IP pública) y el SG solo acepta 8080 desde 10.0.0.0/8; validación que impide `cidr_api = 0.0.0.0/0` |

## 📌 Funciones internas aplicadas

| Función | Uso |
|---|---|
| `lower` + `replace` | normalizar el prefijo del proyecto |
| `cidrsubnet` | calcular el CIDR de cada subred |
| `slice` + `min` + `length` | tomar hasta dos zonas de disponibilidad sin fallar |
| `lookup` | perfil por ambiente y tipo de instancia |
| `merge` | etiquetas comunes + específicas, con tag condicional |
| `format` | nombres de recursos y Security Groups |
| `contains` | validación de `var.ambiente` |

## 🔎 Resultados reales de la verificación

| Comprobación | Resultado |
|---|---|
| `terraform fmt -check -recursive` | sin diferencias |
| `terraform init -backend=false` | Successfully initialized (módulo S3 4.11.0 descargado) |
| `terraform validate` | **Success! The configuration is valid.** |
| `terraform init -reconfigure` (backend S3) | **Error: ExpiredToken** (credenciales de AWS Academy caducadas) |
| `terraform plan -var="ambiente=dev"` | no ejecutable con el backend pendiente (mismo motivo) |

Para completar la ejecución en AWS se entrega `scripts/ejecucion_aws.sh`, que ejecuta y guarda la salida real de cada paso:
bucket del estado (único), `init -migrate-state`, `plan` dev y prod, `apply`, verificación de recursos, prueba de drift (cambio de etiqueta fuera de Terraform y corrección con `apply`) y `destroy`.
