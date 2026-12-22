output "crd_import_ids" {
  description = "Kubernetes manifest import IDs keyed by CRD name."

  value = tomap({
    for name, crd in local.crds :
    name => "apiVersion=${crd.apiVersion},kind=${crd.kind},name=${name}"
  })
}
