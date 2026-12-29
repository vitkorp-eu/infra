terraform {
  required_version = ">= 1.13"

  required_providers {
    oci = {
      source  = "oracle/oci"
      version = "~> 10.1"
    }
    infisical = {
      source  = "infisical/infisical"
      version = "~> 0.20"
    }
    github = {
      source  = "integrations/github"
      version = "~> 6.13"
    }
  }
}

provider "oci" {
  region              = var.region
  auth                = "SecurityToken"
  config_file_profile = "DEFAULT"
}

provider "infisical" {
  host = "https://eu.infisical.com"
}

locals {
  infisical_project_id = "6a74a2ae-9ffc-4a5d-9354-635762c60e96"
}

provider "github" {
  owner = local.repository_owner
}

locals {
  repository_owner = "vitkorp-eu"
  repository_name  = "infra"
  repository       = "${local.repository_owner}/${local.repository_name}"
}
