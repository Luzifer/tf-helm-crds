# tf-helm-crds

Manage the Kubernetes CustomResourceDefinitions (CRDs) shipped in a Helm chart's
`crds/` directory. Helm installs those CRDs on initial installation but leaves
them alone during upgrades. This module reads them from the selected chart
version and manages each one as an OpenTofu `kubernetes_manifest`. Bump
`chart_version` alongside the Helm release version to pick up CRD changes on the
next `tofu apply`. [Helm CRD lifecycle](https://helm.sh/docs/chart_best_practices/custom_resource_definitions/)

## Requirements

The examples, including the `for_each` import block, require OpenTofu 1.7.0 or
Terraform 1.7.0 at minimum.
[OpenTofu 1.7 release notes](https://opentofu.org/docs/v1.7/intro/whats-new/#loopable-import-blocks),
[Terraform 1.7.0 release notes](https://github.com/hashicorp/terraform/releases/tag/v1.7.0)

## Install and upgrade

Configure the Kubernetes provider for the target cluster. The Kubernetes API
must be reachable during planning, and the apply identity needs permission to
manage cluster-scoped CRDs.
[Kubernetes manifest resource](https://github.com/hashicorp/terraform-provider-kubernetes/blob/v2.38.0/docs/resources/manifest.md)

```hcl
module "traefik_crds" {
  source = "git::https://github.com/Luzifer/tf-helm-crds.git?ref=v0.1.0"

  repository    = "https://traefik.github.io/charts"
  chart         = "traefik"
  chart_version = "43.3.1"
  kube_version  = "1.30.0"
}

resource "helm_release" "traefik" {
  name       = "traefik"
  repository = "https://traefik.github.io/charts"
  chart      = "traefik"
  version    = "43.3.1"
  skip_crds  = true

  depends_on = [module.traefik_crds]
}
```

Set `skip_crds = true` on the Helm release, or pass `--skip-crds` when installing
with the Helm CLI. Apply the CRDs before installing or upgrading a CLI-managed
release. Both this setting and the module apply only to CRDs shipped in
`crds/`. Helm manages CRDs rendered from `templates/` as part of the release
lifecycle.
[Helm release resource](https://github.com/hashicorp/terraform-provider-helm/blob/v3.1.1/docs/resources/release.md)

The Git source pins the `v0.1.0` tag. Use `?ref=develop` to follow the development
branch. Run `tofu init` after adding the module.

Review the plan for CRD deletions and replacements before applying. Deleting a
CRD also deletes its custom resources. Before upgrading or rolling back, check
the chart's CRD migration instructions, especially if the CRD versions or
storage schema changed.

### Field ownership conflicts

`force_field_manager` is a boolean module input that defaults to `false`.
With the default, Kubernetes rejects Server-Side Apply requests that change
fields owned by another field manager. Set `force_field_manager = true` in the
module block to overwrite conflicting field values and take ownership of those
fields. This setting applies to all CRDs managed by that module instance.
[Kubernetes Server-Side Apply conflicts](https://kubernetes.io/docs/reference/using-api/server-side-apply/#conflicts)

## Adopt CRDs already installed by Helm

If Helm already installed the CRDs, set `skip_crds = true` and import them into
OpenTofu state in place. Use the same `module "traefik_crds"` block as above.
Set its `chart_version` to a version whose CRDs are all confirmed to exist in
the cluster. Start with the chart version that originally installed the CRDs,
since subsequent Helm upgrades may have left them untouched. Add the following
to your root configuration. [OpenTofu import block](https://opentofu.org/docs/language/import/)

```hcl
import {
  for_each = module.traefik_crds.crd_import_ids
  to       = module.traefik_crds.kubernetes_manifest.crds[each.key]
  id       = each.value
}
```

```sh
tofu plan -out=crd-import.tfplan
tofu apply crd-import.tfplan
```

Review the saved plan before applying. OpenTofu can update the imported CRDs in
the same apply if the manifests differ. After the import succeeds, remove the
import block, bump `chart_version` in the module to the target version, and
review and apply the upgrade in a separate plan.

A successful import leaves Kubernetes field ownership in place. The first
change after import can therefore fail with a field ownership conflict. Set
`force_field_manager = true` in the module block before applying changes that
need to take ownership of fields still managed by another field manager.
