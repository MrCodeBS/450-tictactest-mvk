# =============================================================================
# Umgebung: staging
# Root-Modul mit eigenem State (envs/staging/terraform.tfstate).
# Die Ressourcen selbst sind nur einmal beschrieben: ../../modules/tictactest
# =============================================================================
terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

locals {
  environment = "staging"
}

provider "aws" {
  region = "us-east-1"

  default_tags {
    tags = {
      Project     = "tictactest"
      Environment = local.environment
      ManagedBy   = "OpenTofu"
    }
  }
}

module "tictactest" {
  source = "../../modules/tictactest"

  environment   = local.environment
  aws_region    = "us-east-1"
  instance_type = "t2.micro"

  # Bei der Uebernahme (2026-12-09) stand hier bucket_stack_name = "tictactest-dev-buckets", damit die
  # Frontend-URL gleich bleibt (Stack-Name ist ForceNew). Seit dem Neuaufbau im Isolationstest heisst
  # der Stack regulaer "tictactest-staging-buckets" - die Uebersteuerung ist nicht mehr noetig.
}
