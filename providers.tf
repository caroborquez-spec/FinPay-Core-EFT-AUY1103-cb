terraform {
  # use_lockfile en backend.tf requiere Terraform 1.10 o superior
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project     = var.project_name
      Environment = var.ambiente
      ManagedBy   = "Terraform"
      Owner       = var.student_initials
    }
  }
}
