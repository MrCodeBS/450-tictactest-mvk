# =============================================================================
# Umgebung: prod
# Root-Modul mit eigenem State (envs/prod/terraform.tfstate).
# Gleiches Modul wie staging - nur Name, Tags und Groessen unterscheiden sich.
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
  environment = "prod"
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
}
