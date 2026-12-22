variable "chart" {
  description = "Name of the Helm chart that ships the CRDs."
  type        = string
}

variable "chart_version" {
  description = "Version of the Helm chart to read CRDs from."
  type        = string
}

variable "force_field_manager" {
  description = "Overwrite conflicting CRD fields and take ownership of them during Kubernetes Server-Side Apply."
  type        = bool
  default     = false
}

variable "kube_version" {
  description = "Kubernetes version used when rendering the chart. Null uses Helm's default."
  type        = string
  default     = null
}

variable "repository" {
  description = "Repository URL for the Helm chart."
  type        = string
}
