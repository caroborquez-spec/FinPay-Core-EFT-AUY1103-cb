###############################################################################
# Backend remoto S3 para el estado de FinPay Core (IL2.3 - IE2.3.1)
# -----------------------------------------------------------------------------
# El bucket del estado debe tener un nombre unico a nivel global en AWS, igual
# que cualquier bucket S3. El valor por defecto es tfstate-finpay-core-cb; si
# ya existe en otra cuenta, use el sufijo de la cuenta (12 digitos):
#
#   ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
#   aws s3api create-bucket --bucket tfstate-finpay-core-cb-$ACCOUNT --region us-east-1
#   aws s3api put-bucket-versioning --bucket tfstate-finpay-core-cb-$ACCOUNT \
#     --versioning-configuration Status=Enabled
#   aws s3api put-bucket-encryption --bucket tfstate-finpay-core-cb-$ACCOUNT \
#     --server-side-encryption-configuration '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'
#   terraform init -migrate-state -backend-config="bucket=tfstate-finpay-core-cb-$ACCOUNT"
#
# El nombre del bucket de comprobantes ya lleva el sufijo de la cuenta
# (locals.bucket_comprobantes) para evitar colisiones.
###############################################################################

terraform {
  backend "s3" {
    bucket       = "tfstate-finpay-core-cb"
    key          = "finpay-core/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
