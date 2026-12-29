# Where OpenTofu keeps its state: the bucket, its access key, and both written to Infisical.
data "oci_objectstorage_namespace" "main" {
  compartment_id = var.oracle_compartment_id
}

resource "oci_objectstorage_bucket" "state" {
  compartment_id = var.oracle_compartment_id
  namespace      = data.oci_objectstorage_namespace.main.namespace
  name           = "tofu-state"
  access_type    = "NoPublicAccess"
  versioning     = "Enabled"

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_identity_customer_secret_key" "state" {
  user_id      = var.oracle_user_id
  display_name = "tofu-state"
}

resource "infisical_secret" "state" {
  for_each = {
    AWS_ACCESS_KEY_ID     = oci_identity_customer_secret_key.state.id
    AWS_SECRET_ACCESS_KEY = oci_identity_customer_secret_key.state.key
    AWS_ENDPOINT_URL_S3   = "https://${data.oci_objectstorage_namespace.main.namespace}.compat.objectstorage.${var.region}.oraclecloud.com"
  }

  workspace_id = local.infisical_project_id
  env_slug     = "dev"
  folder_path  = "/secretspec/infra/default"
  name         = each.key
  value        = each.value
}
