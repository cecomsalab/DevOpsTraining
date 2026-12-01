# Optional exercise, second step: replace infra/keyvault.tf with this file.
# The password is ephemeral (never written to the plan or the state) and is sent
# to Key Vault through the write-only argument value_wo.
# Increase value_wo_version to send a new password (rotation).

data "azurerm_client_config" "current" {}

ephemeral "random_password" "app" {
  length  = 24
  special = true
}

resource "azurerm_key_vault" "main" {
  #checkov:skip=CKV_AZURE_109:The pipeline runner writes the secret over the internet
  #checkov:skip=CKV_AZURE_189:The pipeline runner writes the secret over the internet
  #checkov:skip=CKV2_AZURE_32:Private endpoints add cost and DNS work outside the lab scope
  name                = "kv-${var.prefix}-${random_string.suffix.result}"
  location            = local.location
  resource_group_name = data.azurerm_resource_group.lab.name
  tenant_id           = data.azurerm_client_config.current.tenant_id
  sku_name            = "standard"

  # Access policies instead of Azure RBAC: the lab identity cannot create role assignments.
  rbac_authorization_enabled = false
  soft_delete_retention_days = 7
  purge_protection_enabled   = true

  access_policy {
    tenant_id          = data.azurerm_client_config.current.tenant_id
    object_id          = data.azurerm_client_config.current.object_id
    secret_permissions = ["Get", "List", "Set", "Delete", "Recover"]
  }

  tags = local.tags
}

resource "azurerm_key_vault_secret" "app_password" {
  name             = "app-password"
  value_wo         = ephemeral.random_password.app.result
  value_wo_version = 1
  key_vault_id     = azurerm_key_vault.main.id
  content_type     = "password"
  expiration_date  = "2027-12-31T00:00:00Z"
}

output "key_vault_name" {
  description = "Name of the Key Vault."
  value       = azurerm_key_vault.main.name
}
