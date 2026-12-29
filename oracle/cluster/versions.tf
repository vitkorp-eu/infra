terraform {
  required_version = ">= 1.13"

  required_providers {
    oci = {
      source  = "oracle/oci"
      version = "~> 8.14"
    }
  }
}

provider "oci" {
  region              = var.region
  auth                = "SecurityToken"
  config_file_profile = "DEFAULT"
}
