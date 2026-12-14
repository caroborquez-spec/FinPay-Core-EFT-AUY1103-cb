# TODO (IL2.3 - IE2.3.1): Configura y activa el backend remoto S3 para almacenar el estado de FinPay Core.
# Recuerda crear primero el bucket S3 (o usar uno existente en tu cuenta AWS) y luego ejecutar:
#   terraform init -migrate-state

# terraform {
#   backend "s3" {
#     bucket  = "tfstate-finpay-core-cb"
#     key     = "finpay-core/terraform.tfstate"
#     region  = "us-east-1"
#     encrypt = true
#   }
# }
