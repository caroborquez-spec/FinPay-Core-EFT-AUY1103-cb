###############################################################################
# Backend remoto S3 para el estado de FinPay Core (IL2.3 - IE2.3.1)
# -----------------------------------------------------------------------------
# El bucket se crea una sola vez por CLI:
#   aws s3api create-bucket --bucket tfstate-finpay-core-cb --region us-east-1
#   aws s3api put-bucket-versioning --bucket tfstate-finpay-core-cb \
#     --versioning-configuration Status=Enabled
# Luego:  terraform init -migrate-state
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
