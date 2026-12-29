variable "oracle_compartment_id" {
  description = "OCID of the compartment that holds everything."
  type        = string
}

variable "tofu_state_passphrase" {
  type      = string
  sensitive = true
}

variable "region" {
  type    = string
  default = "eu-turin-1"
}

variable "kubernetes_version" {
  type    = string
  default = "v1.37.1"
}

# The defaults are the whole Always Free Arm allowance.
variable "node_count" {
  type    = number
  default = 1
}

variable "node_ocpus" {
  type    = number
  default = 2
}

variable "node_memory_gb" {
  type    = number
  default = 12
}

# A browser session on a laptop; the workflows use WorkloadIdentityFederation.
variable "oci_auth" {
  type    = string
  default = "SecurityToken"
}
