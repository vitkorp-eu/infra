# GitHub's login to Infisical: no secret, only the repository's own GitHub token.
resource "infisical_identity" "github" {
  name   = "github-infra"
  org_id = "24791acf-fdf7-4f37-9499-4eb686c223d7"
  role   = "no-access"
}

resource "infisical_identity_oidc_auth" "github" {
  identity_id        = infisical_identity.github.id
  oidc_discovery_url = "https://token.actions.githubusercontent.com"
  bound_issuer       = "https://token.actions.githubusercontent.com"
  bound_audiences    = ["https://eu.infisical.com"]
  bound_claims       = { repository = local.repository }
}

resource "infisical_project_identity" "github" {
  project_id  = local.infisical_project_id
  identity_id = infisical_identity.github.id
  roles       = [{ role_slug = "viewer" }]
}
