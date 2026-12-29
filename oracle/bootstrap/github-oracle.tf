# GitHub's login to Oracle: a workflow exchanges its GitHub token for a short Oracle one.
data "oci_identity_domains" "default" {
  compartment_id = var.oracle_compartment_id
  display_name   = "Default"
}

resource "oci_identity_domains_app" "github" {
  idcs_endpoint = local.identity_domain_url
  # Oracle adds the tags schema itself.
  schemas = [
    "urn:ietf:params:scim:schemas:oracle:idcs:App",
    "urn:ietf:params:scim:schemas:oracle:idcs:extension:OCITags",
  ]
  display_name    = "github-infra"
  is_oauth_client = true
  client_type     = "confidential"
  allowed_grants  = ["client_credentials"]
  active          = true

  based_on_template {
    value = "CustomWebAppTemplateId"
  }
}

resource "oci_identity_domains_identity_propagation_trust" "github" {
  idcs_endpoint          = local.identity_domain_url
  schemas                = ["urn:ietf:params:scim:schemas:oracle:idcs:IdentityPropagationTrust"]
  name                   = "github-infra"
  type                   = "JWT"
  issuer                 = "https://token.actions.githubusercontent.com"
  public_key_endpoint    = "https://token.actions.githubusercontent.com/.well-known/jwks"
  subject_type           = "Resource"
  allow_impersonation    = true
  impersonating_resource = local.oracle_resource_type
  claim_propagations     = ["ext_repository", "ext_workflow_ref", "ext_environment"]
  oauth_clients          = [oci_identity_domains_app.github.name]
  active                 = true
}

locals {
  identity_domain_url  = data.oci_identity_domains.default.domains[0].url
  oracle_resource_type = "github_infra"

  # Any workflow of the repository may read. Only the apply workflow on main, in the oracle environment,
  # may change things.
  any_workflow   = "request.principal.type='identityfederateddomainapp', request.principal.ext_repository='${local.repository}'"
  apply_workflow = "request.principal.type='identityfederateddomainapp', request.principal.ext_workflow_ref='${local.repository}/.github/workflows/apply.yml@refs/heads/main', request.principal.ext_environment='oracle'"
}

resource "oci_identity_policy" "github" {
  compartment_id = var.oracle_compartment_id
  name           = "github-infra"
  description    = "What the infra repository's workflows may do"

  statements = concat(
    [
      for permission in [
        "inspect compartments", "read virtual-network-family", "read cluster-family",
        "read instance-family", "read instance-agent-plugins", "read bastion-family",
        "read objectstorage-namespaces", "inspect work-requests",
      ] : "allow any-user to ${permission} in tenancy where all {${local.any_workflow}}"
    ],
    [
      for permission in [
        "manage virtual-network-family", "manage cluster-family",
        "manage instance-family", "manage bastion-family",
      ] : "allow any-user to ${permission} in tenancy where all {${local.apply_workflow}}"
    ],
  )
}

resource "infisical_secret" "github_oracle_login" {
  for_each = {
    OCI_TOKEN_EXCHANGE_DOMAIN_URL    = local.identity_domain_url
    OCI_TOKEN_EXCHANGE_CLIENT_ID     = oci_identity_domains_app.github.name
    OCI_TOKEN_EXCHANGE_CLIENT_SECRET = oci_identity_domains_app.github.client_secret
  }

  workspace_id = local.infisical_project_id
  env_slug     = "dev"
  folder_path  = "/secretspec/infra/default"
  name         = each.key
  value        = each.value
}
