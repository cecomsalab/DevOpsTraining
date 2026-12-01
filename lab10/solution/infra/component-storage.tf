# Component: storage
# Owner: peer 2
# A storage account with a blob container. Its settings are published in a ConfigMap.
# Rules: every name starts with "storage", the file depends only on core.tf.

variable "storage_enabled" {
  description = "Deploy the storage component."
  type        = bool
  default     = true
}

variable "storage_container_name" {
  description = "Name of the blob container."
  type        = string
  default     = "appdata"
}

locals {
  storage_count = var.storage_enabled ? 1 : 0
}

resource "azurerm_storage_account" "storage" {
  count = local.storage_count

  name                            = "st${var.prefix}data${random_string.suffix.result}"
  resource_group_name             = data.azurerm_resource_group.team.name
  location                        = local.location
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false
  tags                            = merge(local.tags, { component = "storage" })
}

resource "azurerm_storage_container" "storage" {
  count = local.storage_count

  name                  = var.storage_container_name
  storage_account_id    = azurerm_storage_account.storage[0].id
  container_access_type = "private"
}

resource "kubernetes_namespace_v1" "storage" {
  count = local.storage_count

  metadata {
    name   = "storage"
    labels = { component = "storage", managed_by = "terraform" }
  }
}

# Non secret settings only. Keys and connection strings never go into a ConfigMap.
resource "kubernetes_config_map_v1" "storage" {
  count = local.storage_count

  metadata {
    name      = "storage-settings"
    namespace = kubernetes_namespace_v1.storage[0].metadata[0].name
  }

  data = {
    account_name  = azurerm_storage_account.storage[0].name
    blob_endpoint = azurerm_storage_account.storage[0].primary_blob_endpoint
    container     = var.storage_container_name
  }
}

output "storage_account_name" {
  description = "Name of the storage account (null when the component is disabled)."
  value       = try(azurerm_storage_account.storage[0].name, null)
}
