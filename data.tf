# TODO (IL3.1): Descomenta y completa los Data Sources necesarios para evitar valores hardcodeados.

# data "aws_availability_zones" "available" {
#   state = "available"
# }

# data "aws_ami" "amazon_linux" {
#   most_recent = true
#   owners      = ["amazon"]
#
#   filter {
#     name   = "name"
#     values = ["al2023-ami-2023.*-x86_64"]
#   }
# }
