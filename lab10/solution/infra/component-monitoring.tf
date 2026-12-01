# Component: monitoring
# Owner: peer 3
# A Log Analytics workspace that receives the AKS audit logs and metrics.
# Rules: every name starts with "monitoring", the file depends only on core.tf.

variable "monitoring_enabled" {
  description = "Deploy the monitoring component."
  type        = bool
  default     = true
}

variable "monitoring_retention_days" {
  description = "Days that the logs are kept."
  type        = number
  default     = 30
}

locals {
  monitoring_count = var.monitoring_enabled ? 1 : 0
}

resource "azurerm_log_analytics_workspace" "monitoring" {
  count = local.monitoring_count

  name                = "log-${local.core_name}"
  location            = local.location
  resource_group_name = data.azurerm_resource_group.team.name
  sku                 = "PerGB2018"
  retention_in_days   = var.monitoring_retention_days
  daily_quota_gb      = 0.5 # cost guard for the lab
  tags                = merge(local.tags, { component = "monitoring" })
}

# A separate resource: the cluster definition in core.tf does not change.
resource "azurerm_monitor_diagnostic_setting" "monitoring" {
  count = local.monitoring_count

  name                       = "diag-aks-to-log"
  target_resource_id         = azurerm_kubernetes_cluster.main.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.monitoring[0].id

  enabled_log {
    category = "kube-audit-admin"
  }

  enabled_metric {
    category = "AllMetrics"
  }
}

output "monitoring_workspace_name" {
  description = "Name of the Log Analytics workspace (null when the component is disabled)."
  value       = try(azurerm_log_analytics_workspace.monitoring[0].name, null)
}
