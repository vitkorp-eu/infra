# The repository's side: applying waits for an approval and only runs from main.
data "github_user" "current" {
  username = ""
}

resource "github_repository_environment" "oracle" {
  repository  = local.repository_name
  environment = "oracle"

  reviewers {
    users = [data.github_user.current.id]
  }

  deployment_branch_policy {
    protected_branches     = false
    custom_branch_policies = true
  }
}

resource "github_repository_environment_deployment_policy" "main" {
  repository     = local.repository_name
  environment    = github_repository_environment.oracle.environment
  branch_pattern = "main"
}

resource "github_actions_variable" "infisical_identity_id" {
  repository    = local.repository_name
  variable_name = "INFISICAL_IDENTITY_ID"
  value         = infisical_identity.github.id
}

# main takes changes only through pull requests, administrators included.
resource "github_branch_protection" "main" {
  repository_id  = local.repository_name
  pattern        = "main"
  enforce_admins = true

  required_pull_request_reviews {
    required_approving_review_count = 0
  }
}
