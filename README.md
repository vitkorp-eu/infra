# infra

Deployment files.

## Local cluster

Needs Docker or Podman. `nix develop`, or direnv, provides the tools.

```sh
kind create cluster --name local
kubectl --context kind-local apply --server-side --force-conflicts -k platform/argocd
kind delete cluster --name local
```

## Oracle cluster

`oracle/bootstrap/`, applied once, creates the bucket for OpenTofu's state and its access key.
`oracle/cluster/` creates the network, the Kubernetes cluster and the bastion that reaches it. Needs
access to the Oracle account and to the Infisical project in `secretspec.toml`. In the devshell, log
in to both:

```sh
oci session authenticate --region eu-turin-1 --profile-name DEFAULT
infisical login --domain https://eu.infisical.com
export INFISICAL_AUTH_METHOD=token
export INFISICAL_TOKEN="$(infisical user get token --plain --domain https://eu.infisical.com)"
```

Preview the cluster changes:

```sh
cd oracle/cluster
secretspec run --profile default -- tofu init
secretspec run --profile default -- tofu plan
```

### Bootstrap

Only for a new setup, one without the state bucket. Store the OCIDs of the tenancy and of your
user; the state passphrase is generated on first use. The state starts on your machine, then moves
into the bucket it created.

```sh
cd oracle/bootstrap
secretspec set --profile default TF_VAR_oracle_compartment_id
secretspec set --profile default TF_VAR_oracle_user_id

mv backend.tf backend.tf.off
secretspec run --profile default -- tofu init
secretspec run --profile default -- tofu apply

mv backend.tf.off backend.tf
secretspec run --profile default -- tofu init -migrate-state
```

A new Oracle key takes a few minutes to work: if the last command fails with
`SignatureDoesNotMatch`, run it again.

Licensed under the AGPL-3.0-only, see LICENSE.
