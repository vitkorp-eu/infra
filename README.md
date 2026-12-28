# infra

Deployment files.

## Local cluster

Needs Docker or Podman. `nix develop`, or direnv, provides the tools.

```sh
kind create cluster --name local
kubectl --context kind-local apply --server-side --force-conflicts -k platform/argocd
kind delete cluster --name local
```

Licensed under the AGPL-3.0-only, see LICENSE.
