#!/usr/bin/env bash
# =============================================================================
# FinPay Core - EFT AUY1103 - secuencia completa en AWS Academy
# Uso:  bash scripts/ejecucion_aws.sh
# Requiere credenciales vigentes en el entorno:
#   export AWS_ACCESS_KEY_ID=...  AWS_SECRET_ACCESS_KEY=...  AWS_SESSION_TOKEN=...
#
# Cada paso guarda su salida real en evidencias/registros/ SOLO si el comando
# termino con exito. Si un comando falla, la salida se guarda en un archivo
# *_ERROR.txt y el script se detiene (set -euo pipefail).
# =============================================================================
set -euo pipefail

# Region base del proyecto (FinPay Core): us-east-1
export AWS_REGION="us-east-1"
export AWS_DEFAULT_REGION="us-east-1"

cd "$(dirname "$0")/.."
E="evidencias/registros"
mkdir -p "$E"

# --- utilidades -------------------------------------------------------------
# run_ev <archivo_evidencia> <comando> [args...]
run_ev() {
  local destino="$1"; shift
  local tmp
  tmp="$(mktemp)"
  echo "\$ $*"
  if "$@" >"$tmp" 2>&1; then
    mv "$tmp" "$destino"
    echo "  OK -> $destino"
  else
    local rc=$?
    mv "$tmp" "${destino%.txt}_ERROR.txt"
    echo "  FALLO (codigo $rc) -> ${destino%.txt}_ERROR.txt"
    exit "$rc"
  fi
}

echo "== 0. Requisitos: Terraform >= 1.10.0 =="
TFVER=$(terraform version -json 2>/dev/null | python3 -c "import sys,json;print(json.load(sys.stdin)['terraform_version'])" 2>/dev/null || terraform version | head -1 | awk '{print $2}')
echo "Terraform: $TFVER"
case "$TFVER" in
  0.*|1.[0-9].*) echo "ERROR: se requiere Terraform >= 1.10.0 por use_lockfile"; exit 1 ;;
esac

echo "== 0b. Identidad y cuenta =="
run_ev "$E/00_cuenta.txt" aws sts get-caller-identity --query Account --output text
ACCOUNT=$(tr -d '[:space:]' < "$E/00_cuenta.txt")
echo "Cuenta: $ACCOUNT"
[ -n "$ACCOUNT" ] && [ "$ACCOUNT" != "None" ] || { echo "ERROR: no se pudo obtener la cuenta"; exit 1; }

echo "== 1. Bucket del estado (nombre unico con la cuenta) =="
STATE_BUCKET="tfstate-finpay-core-cb-${ACCOUNT}"
echo "Bucket del estado: $STATE_BUCKET"

# Creacion segura: si el bucket ya existe y es nuestro, no se recrea.
if aws s3api head-bucket --bucket "$STATE_BUCKET" 2>/dev/null; then
  echo "El bucket ya existe: se reutiliza sin recrearlo."
  echo "bucket existente: $STATE_BUCKET" > "$E/01_bucket_estado.txt"
else
  run_ev "$E/01_bucket_estado.txt" aws s3api create-bucket --bucket "$STATE_BUCKET" --region us-east-1
fi

run_ev "$E/01_versioning_put.txt" aws s3api put-bucket-versioning \
  --bucket "$STATE_BUCKET" --versioning-configuration Status=Enabled
run_ev "$E/01_encryption_put.txt" aws s3api put-bucket-encryption \
  --bucket "$STATE_BUCKET" \
  --server-side-encryption-configuration '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'

run_ev "$E/01b_versioning.txt" aws s3api get-bucket-versioning --bucket "$STATE_BUCKET"
grep -q '"Enabled"' "$E/01b_versioning.txt" || { echo "ERROR: el bucket no tiene versionamiento habilitado"; exit 1; }
run_ev "$E/01b_encryption.txt" aws s3api get-bucket-encryption --bucket "$STATE_BUCKET"
grep -q 'AES256' "$E/01b_encryption.txt" || { echo "ERROR: el bucket no tiene cifrado AES256 habilitado"; exit 1; }
echo "Bucket del estado verificado: versionamiento y cifrado activos."

echo "== 2. Inicializacion con migracion de estado (mismo bucket dinamico) =="
run_ev "$E/02_init_migrate_state.txt" terraform init -migrate-state -input=false \
  -backend-config="bucket=${STATE_BUCKET}"

echo "== 3. Formato y validacion =="
run_ev "$E/03_fmt.txt" terraform fmt -check -recursive
run_ev "$E/03_validate.txt" terraform validate

echo "== 4. Plan dev y prod =="
run_ev "$E/04_plan_dev.txt"  terraform plan -var="ambiente=dev"  -input=false -no-color -out=dev.tfplan
run_ev "$E/04_plan_prod.txt" terraform plan -var="ambiente=prod" -input=false -no-color -out=prod.tfplan

echo "== 5. Apply del plan dev =="
run_ev "$E/05_apply_dev.txt" terraform apply -input=false -no-color -auto-approve dev.tfplan

echo "== 6. Verificacion de recursos =="
run_ev "$E/06_state_list.txt" terraform state list
run_ev "$E/06_outputs.txt"    terraform output -no-color
run_ev "$E/06_ec2.txt" aws ec2 describe-instances \
  --filters "Name=tag:Owner,Values=cb" "Name=tag:Project,Values=finpay-core" "Name=tag:Environment,Values=dev" \
  --query "Reservations[].Instances[].[Tags[?Key=='Name']|[0].Value,State.Name,InstanceType,PublicIpAddress]" \
  --output text
run_ev "$E/06_s3_versioning.txt" aws s3api get-bucket-versioning --bucket "finpay-core-dev-cb-${ACCOUNT}"
run_ev "$E/06_alarmas.txt" aws cloudwatch describe-alarms \
  --query "MetricAlarms[?starts_with(AlarmName,'finpay')].[AlarmName,StateValue]" --output text

echo "== 7. Prueba de drift (solo recursos FinPay Core en dev) =="
# La instancia app (aws_instance.app) tiene Name = finpay-core-dev-cb-app.
# La API comparte Owner/Project/Environment, por eso se agrega el filtro por Name
# para seleccionar solo la instancia app y no tocar la API.
FILTROS_DRIFT=("Name=tag:Owner,Values=cb" "Name=tag:Project,Values=finpay-core" \
               "Name=tag:Environment,Values=dev" "Name=instance-state-name,Values=running" \
               "Name=tag:Name,Values=finpay-core-dev-cb-app")
run_ev "$E/07_id_instancia.txt" aws ec2 describe-instances --filters "${FILTROS_DRIFT[@]}" \
  --query "Reservations[].Instances[].InstanceId" --output text
# Se exige exactamente una instancia: con 0 o mas de 1 no se modifica nada.
IDS_ENCONTRADOS=$(tr -s '[:space:]' '\n' < "$E/07_id_instancia.txt" | sed '/^$/d')
NUM_INSTANCIAS=$(printf '%s\n' "$IDS_ENCONTRADOS" | grep -c . || true)
if [ "$NUM_INSTANCIAS" -ne 1 ]; then
  {
    echo "Guardia de la prueba de drift: se encontraron ${NUM_INSTANCIAS} instancias."
    echo "Filtros: Owner=cb, Project=finpay-core, Environment=dev, estado=running, Name=finpay-core-dev-cb-app"
    echo "No se modifico ninguna instancia."
    echo "IDs encontrados:"
    printf '%s\n' "$IDS_ENCONTRADOS"
  } > "$E/07_guardia_ERROR.txt"
  echo "ERROR: se esperaba exactamente 1 instancia FinPay Core en dev y se encontraron ${NUM_INSTANCIAS}; no se realizan cambios."
  exit 1
fi
ID="$IDS_ENCONTRADOS"
echo "Instancia unica para la prueba de drift: $ID"

run_ev "$E/07_drift_manual.txt" aws ec2 create-tags --resources "$ID" --tags Key=Name,Value="finpay-drift-cb"
run_ev "$E/07_plan_drift.txt" terraform plan -var="ambiente=dev" -input=false -no-color
# La correccion afecta solo a la instancia app: no toca la API ni intenta crear
# los 4 recursos del bucket S3 que siguen pendientes por la SCP.
run_ev "$E/07_apply_correccion.txt" terraform apply -var="ambiente=dev" -input=false -no-color -auto-approve -target=aws_instance.app
run_ev "$E/07_plan_post_correccion.txt" terraform plan -var="ambiente=dev" -input=false -no-color

echo "== 8. Destruccion =="
run_ev "$E/08_destroy.txt" terraform destroy -var="ambiente=dev" -input=false -no-color -auto-approve

echo "== 9. Estado real de las instancias despues del destroy =="
run_ev "$E/08_ec2_restantes.txt" aws ec2 describe-instances \
  --filters "Name=tag:Owner,Values=cb" "Name=tag:Project,Values=finpay-core" "Name=tag:Environment,Values=dev" \
  --query "Reservations[].Instances[].[InstanceId,State.Name,StateTransitionReason,Tags[?Key=='Name']|[0].Value]" \
  --output text
ESTADOS=$(cut -f2 "$E/08_ec2_restantes.txt" | sort -u | paste -sd, -)
echo "Estados informados por AWS: $ESTADOS"

echo "Listo. Revisa las salidas reales en $E"
