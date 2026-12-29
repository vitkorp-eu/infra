# infra

Deployment files.

`nix develop`, or direnv, provides the tools.

| Path               | What it holds                                                                   |
| ------------------ | ------------------------------------------------------------------------------- |
| `platform/`        | What runs inside the cluster.                                                   |
| `oracle/cluster/`  | The network, the Kubernetes cluster and the bastion that reaches it.            |
| `oracle/bootstrap/`| The bucket for OpenTofu's state, its key and the workflows' logins.             |

## Changing the cluster

`main` takes changes through pull requests only. A pull request previews the changes to
`oracle/cluster/` with a login that can only read. Merging plans again and applies after an approval
in the `oracle` environment.

To preview from a laptop, with access to the Oracle account and the Infisical project in
`secretspec.toml`:

```sh
oci session authenticate --region eu-turin-1 --profile-name DEFAULT
infisical login --domain https://eu.infisical.com
export INFISICAL_AUTH_METHOD=token
export INFISICAL_TOKEN="$(infisical user get token --plain --domain https://eu.infisical.com)"

cd oracle/cluster
secretspec run --profile default -- tofu init
secretspec run --profile default -- tofu plan
```

## Bootstrap

Applied from a laptop, when something in `oracle/bootstrap/` changes. After the logins above, also
log in to GitHub:

```sh
nix shell --inputs-from . nixpkgs#gh
gh auth login

cd oracle/bootstrap
secretspec run --profile default -- tofu init
secretspec run --profile default -- tofu apply
```

### New setup

Without the state bucket, the state starts on your machine and then moves into the bucket it creates.
Store the OCIDs of the tenancy and of your user first; the state passphrase is generated on first use.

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

## Local cluster

For trying things out. Needs Docker or Podman.

```sh
kind create cluster --name local
kubectl --context kind-local apply --server-side --force-conflicts -k platform/argocd
kind delete cluster --name local
```

Licensed under the AGPL-3.0-only, see LICENSE.
