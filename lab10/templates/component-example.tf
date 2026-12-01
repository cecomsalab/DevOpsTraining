# Template for a new component. Copy it to infra/component-<name>.tf
# and replace every "example" with the component name.
#
# Rules that make merges conflict free and order independent:
#   1. One new file per component. Never edit shared files.
#   2. Every name (variables, locals, resources, outputs) starts with the component name.
#   3. Every variable has a default value.
#   4. Use only core values: local.location, local.tags, local.core_name,
#      data.azurerm_resource_group.team, azurerm_kubernetes_cluster.main, random_string.suffix.
#   5. Never reference another component.
#   6. Kubernetes objects go into the component's own namespace.

variable "example_enabled" {
  description = "Deploy the example component."
  type        = bool
  default     = true
}

locals {
  example_count = var.example_enabled ? 1 : 0
}

resource "kubernetes_namespace_v1" "example" {
  count = local.example_count

  metadata {
    name   = "example"
    labels = { component = "example", managed_by = "terraform" }
  }
}

resource "kubernetes_config_map_v1" "example" {
  count = local.example_count

  metadata {
    name      = "example-settings"
    namespace = kubernetes_namespace_v1.example[0].metadata[0].name
  }

  data = {
    owner = "replace-with-the-owner-name"
  }
}

output "example_namespace" {
  description = "Namespace of the example component (null when disabled)."
  value       = try(kubernetes_namespace_v1.example[0].metadata[0].name, null)
}
