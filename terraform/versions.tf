# =============================================================================
# versions.tf — Restrições de versão do Terraform e dos providers
# TODO: Atualize as versões conforme novos releases forem homologados
# =============================================================================

terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# -----------------------------------------------------------------------------
# Provider AWS — a região é parametrizada via variável para facilitar
# o uso em diferentes ambientes (dev, prod, Learn Lab)
# -----------------------------------------------------------------------------
provider "aws" {
  region = var.aws_region
}

