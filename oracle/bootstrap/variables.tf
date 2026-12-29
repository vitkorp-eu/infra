variable "oracle_compartment_id" {
  description = "OCID of the compartment that holds everything."
  type        = string
}

variable "oracle_user_id" {
  description = "OCID of the Oracle user that owns the state key."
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
