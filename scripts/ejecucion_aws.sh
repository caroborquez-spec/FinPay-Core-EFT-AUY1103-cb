#!/usr/bin/env bash
# =============================================================================
# FinPay Core - EFT AUY1103 - secuencia completa en AWS Academy
# Uso:  bash scripts/ejecucion_aws.sh
# Requiere credenciales vigentes en el entorno:
#   export AWS_ACCESS_KEY_ID=...  AWS_SECRET_ACCESS_KEY=...  AWS_SESSION_TOKEN=...
# Cada paso deja su salida real en evidencias/registros/
# =============================================================================
set -uo pipefail
cd "$(dirname "$0")/.."
E="evidencias/registros"
mkdir -p "$E"

echo "== 0. Requisitos: Terraform >= 1.10.0 y cuenta =="
TFVER=$(terraform version -json 2>/dev/null | python3 -c "import sys,json;print(json.load(sys.stdin)['terraform_version'])" 2>/dev/null || terraform version | head -1)
echo "Terraform: $TFVER"
case "$TFVER" in
  0.*|1.[0-9].*) echo "ERROR: se requiere Terraform >= 1.10.0 por use_lockfile"; exit 1 ;;
esac

echo "== 0b. Identidad y cuenta =="
ACCOUNT=$(aws sts get-caller-identity --query Account --output text | tee "$E/00_cuenta.txt")
echo "Cuenta: $ACCOUNT"

echo "== 1. Bucket del estado (unico) y versionamiento/cifrado =="
STATE_BUCKET="tfstate-finpay-core-cb-${ACCOUNT}"
aws s3api create-bucket --bucket "$STATE_BUCKET" --region us-east-1 2>&1 | tee "$E/01_bucket_estado.txt"
aws s3api put-bucket-versioning --bucket "$STATE_BUCKET" \
  --versioning-configuration Status=Enabled 2>&1 | tee -a "$E/01_bucket_estado.txt"
aws s3api put-bucket-encryption --bucket "$STATE_BUCKET" \
  --server-side-encryption-configuration '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}' 2>&1 | tee -a "$E/01_bucket_estado.txt"
aws s3api get-bucket-versioning --bucket "$STATE_BUCKET" 2>&1 | tee "$E/01b_versioning.txt"

echo "== 2. Inicializacion con migracion de estado =="
terraform init -migrate-state -input=false \
  -backend-config="bucket=${STATE_BUCKET}" 2>&1 | tee "$E/02_init_migrate_state.txt"

echo "== 3. Formato y validacion =="
terraform fmt -check -recursive 2>&1 | tee "$E/03_fmt.txt"
terraform validate 2>&1 | tee "$E/03_validate.txt"

echo "== 4. Plan dev y prod =="
terraform plan -var="ambiente=dev"  -input=false -no-color -out=dev.tfplan  2>&1 | tee "$E/04_plan_dev.txt"
terraform plan -var="ambiente=prod" -input=false -no-color -out=prod.tfplan 2>&1 | tee "$E/04_plan_prod.txt"

echo "== 5. Apply dev =="
terraform apply -input=false -no-color -auto-approve dev.tfplan 2>&1 | tee "$E/05_apply_dev.txt"

echo "== 6. Verificacion de recursos =="
terraform state list 2>&1 | tee "$E/06_state_list.txt"
terraform output -no-color 2>&1 | tee "$E/06_outputs.txt"
aws ec2 describe-instances --filters "Name=tag:Owner,Values=cb" \
  --query "Reservations[].Instances[].[Tags[?Key=='Name']|[0].Value,State.Name,InstanceType,PublicIpAddress]" \
  --output text 2>&1 | tee "$E/06_ec2.txt"
aws s3api get-bucket-versioning --bucket "finpay-core-dev-cb-${ACCOUNT}" 2>&1 | tee "$E/06_s3_versioning.txt"
aws cloudwatch describe-alarms --query "MetricAlarms[?starts_with(AlarmName,'finpay')].[AlarmName,StateValue]" --output text 2>&1 | tee "$E/06_alarmas.txt"

echo "== 7. Prueba de drift =="
# Cambia una etiqueta fuera de Terraform y observa que el plan la detecta
ID=$(aws ec2 describe-instances --filters "Name=tag:Owner,Values=cb" "Name=instance-state-name,Values=running" \
  --query "Reservations[0].Instances[0].InstanceId" --output text)
aws ec2 create-tags --resources "$ID" --tags Key=Name,Value="finpay-drift-cb" 2>&1 | tee "$E/07_drift_manual.txt"
terraform plan -var="ambiente=dev" -input=false -no-color 2>&1 | tee "$E/07_plan_drift.txt"
# terraform apply devuelve la etiqueta a su estado declarado
terraform apply -var="ambiente=dev" -input=false -no-color -auto-approve 2>&1 | tee "$E/07_apply_correccion.txt"
terraform plan -var="ambiente=dev" -input=false -no-color 2>&1 | tee "$E/07_plan_post_correccion.txt"

echo "== 8. Destruccion =="
terraform destroy -var="ambiente=dev" -input=false -no-color -auto-approve 2>&1 | tee "$E/08_destroy.txt"

echo "Listo. Revisa las salidas reales en $E"
