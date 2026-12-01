# Optional exercise: copy this file into the infra folder.
# A Key Vault keeps a generated password. Terraform state still contains the value,
# which is why the state file must be protected (remote backend, restricted access).

data "azurerm_client_config" "current" {}

resource "random_password" "app" {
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
  name            = "app-password"
  value           = random_password.app.result
  key_vault_id    = azurerm_key_vault.main.id
  content_type    = "password"
  expiration_date = "2027-12-31T00:00:00Z"
}

output "key_vault_name" {
  description = "Name of the Key Vault."
  value       = azurerm_key_vault.main.name
}

output "app_password" {
  description = "Generated password (hidden in the plan and in the output list)."
  value       = random_password.app.result
  sensitive   = true
}
