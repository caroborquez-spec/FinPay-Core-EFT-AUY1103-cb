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
| AWS Academy | credenciales vigentes | Ejecución real registrada el 15-dic-2026 (hora local; 16-dic-2026 en UTC); la SCP del laboratorio bloquea el bucket del módulo S3 (ver abajo) |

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
- **Rol e instance profile de IAM** (`aws_iam_role`, `aws_iam_role_policy`, `aws_iam_instance_profile`) con permisos mínimos `logs:CreateLogStream` y `logs:PutLogEvents` sobre el Log Group, para que la instancia pueda enviar logs; se crea solo cuando el monitoreo está activo.

## ✅ Ejecución real en AWS (15-dic-2026, hora local; 16-dic-2026 UTC)

Ejecutado con credenciales vigentes de AWS Academy (cuenta `<account_id>`, rol `voclabs`, región `us-east-1`, Terraform 1.17.1). El script `scripts/ejecucion_aws.sh` contiene la secuencia prevista completa; en esta ejecución real se detuvo en el `apply` de dev por la SCP del laboratorio (ver Limitación), de modo que las pruebas posteriores de drift, corrección y `destroy` se ejecutaron manualmente, por separado. Cada resultado está respaldado por la salida real guardada en `evidencias/registros/`.

Los archivos de `evidencias/registros/` son salidas literales de los comandos ejecutados en el laboratorio, por lo que conservan los identificadores reales de la cuenta y de la política SCP; en este README, en el informe y en la sección de limitación esos valores se presentan como `<account_id>`, `<IP pública>`, `<org_id>` y `<scp_policy_id>`. Los archivos `01_versioning_put.txt`, `01_encryption_put.txt`, `05c_delete_bucket.txt` y `07_drift_manual.txt` están vacíos porque corresponden a comandos `aws` exitosos que no imprimen salida; `03_fmt.txt` está vacío porque `terraform fmt -check` no encontró diferencias; `08_state_post_destroy.txt` está vacío porque `terraform state list` no devolvió recursos después del `destroy`.

| Paso | Resultado real | Evidencia |
|---|---|---|
| `terraform fmt -check -recursive` | sin diferencias | `03_fmt.txt` |
| `terraform validate` | **Success! The configuration is valid.** | `03_validate.txt` |
| Bucket del estado `tfstate-finpay-core-cb-<account_id>` | creado o reutilizado; versionamiento `Enabled`; cifrado `AES256` (ambos verificados) | `01_*`, `01b_versioning.txt`, `01b_encryption.txt` |
| `terraform init -migrate-state -backend-config="bucket=..."` | **Successfully configured the backend "s3"!** (módulo S3 4.11.0 descargado) | `02_init_migrate_state.txt` |
| `terraform plan -var="ambiente=dev"` | `Plan: 20 to add, 0 to change, 0 to destroy` | `04_plan_dev.txt` |
| `terraform plan -var="ambiente=prod"` | `Plan: 25 to add, 0 to change, 0 to destroy` | `04_plan_prod.txt` |
| `terraform apply` (dev) | 16 recursos creados; se detiene al leer el bucket del módulo S3 (ver limitación) | `05_apply_dev_ERROR.txt`, `06_state_list.txt` |
| Verificación en AWS | `finpay-core-dev-cb-app` running t3.micro, IP pública `<IP pública>`; `finpay-core-dev-cb-api` running, sin IP pública, IP privada `10.10.11.65` | `06_ec2.txt`, `06_outputs.txt` |
| Prueba de drift | cambio manual de la etiqueta `Name` en la instancia app → `Plan: 4 to add, 1 to change, 0 to destroy`; el `apply` corrige solo `aws_instance.app` y el plan siguiente queda en `Plan: 4 to add, 0 to change, 0 to destroy`: el drift de la instancia app quedó corregido, pero siguen pendientes los 4 recursos del bucket S3 (bucket, bloqueo de acceso público, cifrado y versionamiento) por la restricción SCP de AWS Academy. Drift y corrección se ejecutaron manualmente, por separado del script; el script exige exactamente una instancia (`Name=finpay-core-dev-cb-app`) antes de modificarla | `07_id_instancia.txt`, `07_plan_drift.txt`, `07_apply_correccion.txt`, `07_plan_post_correccion.txt` |
| `terraform destroy` | **Destroy complete! Resources: 16 destroyed.**; estado vacío; ambas instancias en estado `terminated` (verificado con `aws ec2 describe-instances`) | `08_destroy.txt`, `08_state_post_destroy.txt`, `08_ec2_restantes.txt` |

### Limitación del laboratorio (SCP)

El `apply` del módulo `terraform-aws-modules/s3-bucket/aws` no puede completarse en esta cuenta de AWS Academy porque su política de control de servicios (SCP `<scp_policy_id>`) **deniega explícitamente `s3:GetBucketObjectLockConfiguration`**, y el provider `aws` 5.100 lee esa configuración al gestionar cualquier `aws_s3_bucket`. El error real quedó en `evidencias/registros/05_apply_dev_ERROR.txt`:

```
Error: reading S3 Bucket (finpay-core-dev-cb-<account_id>) object lock configuration: operation error S3: GetObjectLockConfiguration, https response error StatusCode: 403, ... api error AccessDenied: ... is not authorized to perform: s3:GetBucketObjectLockConfiguration ... with an explicit deny in a service control policy: arn:aws:organizations::<org_id>:policy/<org_id>/service_control_policy/<scp_policy_id>
```

El código del proyecto y del módulo no se modificó por esta limitación. El bucket creado quedó ilegible para Terraform, por lo que se retiró del estado (`05b_state_rm_bucket.txt`) y se eliminó (`05c_delete_bucket.txt`). En una cuenta sin esa SCP el mismo código aplica el bucket con versionamiento, cifrado AES256 y bloqueo de acceso público.

### Pendiente de verificar

El monitoreo (Log Group, alarma de CPU, agente de CloudWatch, rol e instance profile de IAM con `logs:CreateLogStream` y `logs:PutLogEvents`) solo se activa en el perfil `prod`, que fue **planificado** (25 recursos) pero no aplicado. El envío real de logs y el estado de la alarma quedan pendientes de verificación en una cuenta sin la SCP anterior.

---

## 🚀 Cómo ejecutar el proyecto corregido

```bash
# 1. Credenciales del laboratorio
export AWS_ACCESS_KEY_ID=...
export AWS_SECRET_ACCESS_KEY=...
export AWS_SESSION_TOKEN=...
export AWS_REGION=us-east-1
export AWS_DEFAULT_REGION=us-east-1

# 2. Bucket del estado (nombre dinámico único a nivel global)
ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
STATE_BUCKET="tfstate-finpay-core-cb-${ACCOUNT}"
aws s3api head-bucket --bucket "$STATE_BUCKET" 2>/dev/null \
  || aws s3api create-bucket --bucket "$STATE_BUCKET" --region us-east-1
aws s3api put-bucket-versioning --bucket "$STATE_BUCKET" \
  --versioning-configuration Status=Enabled
aws s3api put-bucket-encryption --bucket "$STATE_BUCKET" \
  --server-side-encryption-configuration '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'
aws s3api get-bucket-versioning --bucket "$STATE_BUCKET"    # Status: Enabled
aws s3api get-bucket-encryption --bucket "$STATE_BUCKET"    # SSEAlgorithm: AES256

# 3. Inicializar con el backend S3 (mismo nombre dinámico)
terraform init -migrate-state -backend-config="bucket=${STATE_BUCKET}"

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

El script `scripts/ejecucion_aws.sh` contiene la secuencia prevista completa (bucket del estado, `init -migrate-state`, `plan` de dev y prod, `apply`, verificación, drift con corrección `apply -target=aws_instance.app`, `destroy` y consulta de estado) con `set -euo pipefail` y evidencia solo cuando el comando termina bien. En esta ejecución real se detuvo en el `apply` de dev por la SCP del módulo S3, por lo que las pruebas posteriores de drift, corrección y `destroy` se ejecutaron manualmente, por separado del script, y sus salidas quedaron en `evidencias/registros/`.

---

## 🔧 Correcciones aplicadas sobre el caso original

| Bug intencional / TODO | Corrección |
|---|---|
| Bucket `FinPay_Comprobantes_Bucket` (mayúsculas y `_`) + `acl` deprecado | Reemplazado por el módulo `terraform-aws-modules/s3-bucket/aws` **v4.11.0** (versión fijada en `main.tf`) con versionamiento, cifrado AES256 y bloqueo de acceso público |
| AMI fija `ami-00000000invalid` | `data.aws_ami.amazon_linux.id` vía `locals.ami_id` |
| Output `aws_instance.web_server` inexistente | `aws_instance.app.public_ip` |
| `data.tf` comentado | `aws_availability_zones` + `aws_ami` completados y usados |
| `backend.tf` comentado | Backend S3 activo (`encrypt`, `use_lockfile` y `required_version >= 1.10.0`); el bucket es dinámico (`tfstate-finpay-core-cb-<account_id>`) y se entrega con `-backend-config` |
| Security Groups repetidos | Módulo local `./modules/security_group` con `for_each` |
| Conectividad pública incompleta | Tabla de rutas `aws_route_table.public` con ruta `0.0.0.0/0` al IGW y asociación a cada subred (`aws_route_table_association.public`) |
| `api_gateway` sin uso | Segunda instancia `aws_instance.api` (ampliación propia) en una **subred privada**, con el SG `api_gateway` (8080, solo 10.0.0.0/8) y sin IP pública: es el servicio interno de conciliación |
| Monitoreo incoherente entre locals y main | `local.monitoreo_activo = var.habilitar_monitoreo && local.perfil.habilitar_monitoreo`: el flag global permite, el perfil del ambiente decide (dev: no, prod: sí) |
| `slice()` sin protección | `slice(..., 0, min(2, length(...)))` más el `check "zonas_suficientes"` para avisar si la región tiene menos de dos zonas |
| TODO de variables | `puerto_web`, `puerto_api`, `cidr_web`, `cidr_api`, `instance_types`, `habilitar_backup`, `habilitar_monitoreo` |
| Bucket de comprobantes con nombre global | `bucket = local.bucket_comprobantes` = `finpay-core-<ambiente>-cb-<account_id>` (sufijo de la cuenta) |
| Bucket del estado con nombre global | nombre único `tfstate-finpay-core-cb-<account_id>` entregado siempre con `-backend-config="bucket=..."`; el script comprueba con `head-bucket` si existe antes de crearlo y verifica versionamiento y cifrado |
| Monitoreo sin recolección real | el Log Group solo es el destino: se agrega `user_data` que instala y configura el agente de CloudWatch cuando el monitoreo está activo, y una alarma de CPU sobre la métrica nativa `CPUUtilization`; el agente se ejecuta con un rol e instance profile de IAM de permisos mínimos (`logs:CreateLogStream` y `logs:PutLogEvents` sobre el Log Group) |
| API interna expuesta | La instancia API vive en una subred privada nueva (sin ruta a Internet, sin IP pública) y el SG solo acepta 8080 desde 10.0.0.0/8; validación que impide `cidr_api = 0.0.0.0/0` |
| Script sin detención ante errores | `set -euo pipefail`: cada paso guarda su evidencia en `evidencias/registros/` solo si el comando terminó bien; si falla deja `*_ERROR.txt` y el script se detiene |
| Prueba de drift con filtro insuficiente | La búsqueda de la instancia filtra por `Owner=cb`, `Project=finpay-core`, `Environment=dev`, estado `running` y `Name=finpay-core-dev-cb-app`, para no tocar la API ni recursos ajenos; además se comprueba que exista exactamente una instancia y, si hay cero o más de una, el script se detiene sin crear etiquetas y deja un archivo `07_guardia_ERROR.txt` (ese archivo no está en esta entrega porque la guardia no se disparó; solo se genera si el conteo falla) |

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
| `terraform init -backend=false` | módulo S3 4.11.0 descargado |
| `terraform validate` | **Success! The configuration is valid.** |
| Bucket del estado (cuenta <account_id>) | versionamiento `Enabled` y cifrado `AES256` verificados |
| `terraform init -migrate-state -backend-config="bucket=..."` | backend S3 configurado con éxito |
| `terraform plan` dev / prod | `20 to add` / `25 to add` |
| `terraform apply` dev | 16 recursos creados; se detiene en el bucket del módulo S3 por la SCP del laboratorio (ver arriba) |
| Prueba de drift | detectado en `aws_instance.app` (`4 to add, 1 to change, 0 to destroy`), corregido con `apply -target=aws_instance.app` y confirmado (`4 to add, 0 to change, 0 to destroy`): el drift de la instancia quedó corregido y los 4 recursos del bucket S3 siguen pendientes por la SCP |
| `terraform destroy` | **16 recursos destruidos**, estado vacío; ambas instancias en estado `terminated` según `08_ec2_restantes.txt` |
