#!/usr/bin/env bash
# Runs OpenTofu on oracle/cluster from a GitHub workflow: .github/tofu.sh <tofu arguments>
set -euo pipefail

# A GitHub token that proves which repository and workflow is running.
github_token() {
  curl -sf -H "Authorization: bearer $ACTIONS_ID_TOKEN_REQUEST_TOKEN" \
    "$ACTIONS_ID_TOKEN_REQUEST_URL&audience=$1" | jq -r .value
}

INFISICAL_TOKEN="$(infisical login --method=oidc-auth --domain https://eu.infisical.com \
  --machine-identity-id="$INFISICAL_IDENTITY_ID" \
  --jwt="$(github_token https://eu.infisical.com)" --plain --silent)"
echo "::add-mask::$INFISICAL_TOKEN"
export INFISICAL_TOKEN

export OCI_WORKLOAD_IDENTITY_TOKEN_PATH="$RUNNER_TEMP/github-token.jwt"
(umask 077 && github_token https://cloud.oracle.com >"$OCI_WORKLOAD_IDENTITY_TOKEN_PATH")
export OCI_TOKEN_EXCHANGE_AUTH=OAuthClientCredentials
export OCI_TOKEN_EXCHANGE_REQUESTED_TOKEN_TYPE=urn:oci:token-type:oci-rpst
export OCI_TOKEN_EXCHANGE_RESOURCE_TYPE=github_infra
export OCI_TOKEN_EXCHANGE_SUBJECT_TOKEN_TYPE=jwt
export TF_VAR_oci_auth=WorkloadIdentityFederation

# The logs are public, so the values are hidden from them before OpenTofu runs.
cd oracle/cluster
# The single quotes are meant: the inner shell expands these, once SecretSpec has set them.
# shellcheck disable=SC2016
secretspec run --profile default -- bash -c '
  for value in "$TF_VAR_oracle_compartment_id" "$OCI_TOKEN_EXCHANGE_CLIENT_ID" \
    "$OCI_TOKEN_EXCHANGE_CLIENT_SECRET" "$OCI_TOKEN_EXCHANGE_DOMAIN_URL"; do
    echo "::add-mask::$value"
  done
  tofu init -input=false -lockfile=readonly
  tofu "$@"
' tofu "$@"
