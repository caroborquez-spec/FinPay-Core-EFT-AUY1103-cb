###############################################################################
# Backend remoto S3 para el estado de FinPay Core (IL2.3 - IE2.3.1)
# -----------------------------------------------------------------------------
# El bucket del estado es unico a nivel global y depende de la cuenta, por lo
# que NO se escribe fijo aqui: se pasa siempre con -backend-config y el nombre
# es tfstate-finpay-core-cb-<account_id> (mismo nombre que usa el script).
#
#   ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
#   STATE_BUCKET="tfstate-finpay-core-cb-${ACCOUNT}"
#   aws s3api create-bucket --bucket "$STATE_BUCKET" --region us-east-1
#   aws s3api put-bucket-versioning --bucket "$STATE_BUCKET" --versioning-configuration Status=Enabled
#   aws s3api put-bucket-encryption --bucket "$STATE_BUCKET" \
#     --server-side-encryption-configuration '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'
#   terraform init -migrate-state -backend-config="bucket=${STATE_BUCKET}"
#
# use_lockfile requiere Terraform >= 1.10.0 (declarado en providers.tf).
###############################################################################

terraform {
  backend "s3" {
    # bucket = tfstate-finpay-core-cb-<account_id>  -> se entrega con -backend-config
    key          = "finpay-core/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
