locals {
  # A chart CRD file can contain multiple YAML documents. Normalize CRLF and
  # replace document separators with NUL, which cannot occur literally in YAML.
  yaml_documents = flatten([
    for stream in data.helm_template.chart.crds :
    split("\u0000", replace(replace(stream, "\r\n", "\n"), "/(?m)^---([ \\t]+(#.*)?)?$/", "\u0000"))
  ])

  # Ignore empty and comment-only documents before decoding.
  decoded_documents = [
    for document in local.yaml_documents : yamldecode(document)
    if trimspace(document) != "" && length(regexall("(?m)^[ \\t]*[^# \\t\\n]", document)) > 0
  ]

  # Key resources by CRD name so file moves and reordering preserve addresses.
  crds = {
    for document in local.decoded_documents : document.metadata.name => document
    if try(document.kind == "CustomResourceDefinition", false)
  }
}

data "helm_template" "chart" {
  chart        = var.chart
  kube_version = var.kube_version
  name         = "helm-crds"
  repository   = var.repository
  validate     = false # Render locally without querying the cluster.
  version      = var.chart_version
}

resource "kubernetes_manifest" "crds" {
  for_each = local.crds
  manifest = each.value

  field_manager {
    force_conflicts = var.force_field_manager
  }
}
