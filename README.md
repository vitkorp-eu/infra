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

`oracle/` describes the network, the Kubernetes cluster and the bastion that reaches it. Needs
access to the Oracle account and to the Infisical project in `secretspec.toml`. In the devshell, log
in to both and preview the changes:

```sh
oci session authenticate --region eu-turin-1 --profile-name DEFAULT
infisical login --domain https://eu.infisical.com
export INFISICAL_TOKEN="$(infisical user get token --plain --domain https://eu.infisical.com)"

cd oracle
tofu init
secretspec run --profile default -- tofu plan
```

Licensed under the AGPL-3.0-only, see LICENSE.
