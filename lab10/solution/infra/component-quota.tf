# Component: quota
# Owner: peer 4
# A sandbox namespace with a resource quota, default limits, and team information.
# Rules: every name starts with "quota", the file depends only on core.tf.

variable "quota_enabled" {
  description = "Deploy the quota component."
  type        = bool
  default     = true
}

variable "quota_max_pods" {
  description = "Maximum number of pods in the sandbox namespace."
  type        = string
  default     = "10"
}

locals {
  quota_count = var.quota_enabled ? 1 : 0
}

resource "kubernetes_namespace_v1" "quota" {
  count = local.quota_count

  metadata {
    name   = "sandbox"
    labels = { component = "quota", managed_by = "terraform" }
  }
}

resource "kubernetes_resource_quota_v1" "quota" {
  count = local.quota_count

  metadata {
    name      = "sandbox-quota"
    namespace = kubernetes_namespace_v1.quota[0].metadata[0].name
  }

  spec {
    hard = {
      pods              = var.quota_max_pods
      "requests.cpu"    = "500m"
      "requests.memory" = "512Mi"
      "limits.cpu"      = "1"
      "limits.memory"   = "1Gi"
    }
  }
}

# Pods without requests and limits receive these defaults.
resource "kubernetes_limit_range_v1" "quota" {
  count = local.quota_count

  metadata {
    name      = "sandbox-defaults"
    namespace = kubernetes_namespace_v1.quota[0].metadata[0].name
  }

  spec {
    limit {
      type            = "Container"
      default         = { cpu = "100m", memory = "128Mi" }
      default_request = { cpu = "50m", memory = "64Mi" }
    }
  }
}

resource "kubernetes_config_map_v1" "quota" {
  count = local.quota_count

  metadata {
    name      = "team-info"
    namespace = kubernetes_namespace_v1.quota[0].metadata[0].name
  }

  data = {
    team    = var.team_name
    purpose = "Sandbox for experiments inside fixed limits"
  }
}

output "quota_namespace" {
  description = "Name of the sandbox namespace (null when the component is disabled)."
  value       = try(kubernetes_namespace_v1.quota[0].metadata[0].name, null)
}
