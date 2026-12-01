data "azurerm_resource_group" "lab" {
  name = var.resource_group_name
}

resource "random_string" "suffix" {
  length  = 5
  upper   = false
  special = false
}

locals {
  name     = "${var.prefix}-lab09"
  location = data.azurerm_resource_group.lab.location
  tags = {
    course      = "devops"
    lab         = "09"
    managed_by  = "terraform"
    environment = "dev"
  }
}

resource "azurerm_virtual_network" "main" {
  name                = "vnet-${local.name}"
  location            = local.location
  resource_group_name = data.azurerm_resource_group.lab.name
  address_space       = [var.address_space]
  tags                = local.tags
}

resource "azurerm_subnet" "this" {
  for_each = var.subnets

  name                 = "snet-${each.key}"
  resource_group_name  = data.azurerm_resource_group.lab.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = [cidrsubnet(var.address_space, 8, each.value)]
}

# Fix for CKV2_AZURE_31: every subnet has a network security group.
resource "azurerm_network_security_group" "this" {
  for_each = var.subnets

  name                = "nsg-${local.name}-${each.key}"
  location            = local.location
  resource_group_name = data.azurerm_resource_group.lab.name
  tags                = local.tags
}

resource "azurerm_subnet_network_security_group_association" "this" {
  for_each = var.subnets

  subnet_id                 = azurerm_subnet.this[each.key].id
  network_security_group_id = azurerm_network_security_group.this[each.key].id
}

resource "azurerm_storage_account" "main" {
  # Accepted risks for a short lived, low cost lab. Each skip has a reason.
  #checkov:skip=CKV_AZURE_206:LRS keeps the lab cost low
  #checkov:skip=CKV_AZURE_59:The pipeline runner reaches the account over the internet
  #checkov:skip=CKV2_AZURE_33:Private endpoints add cost and DNS work outside the lab scope
  #checkov:skip=CKV2_AZURE_1:Customer managed keys need a role assignment the lab identity cannot create
  #checkov:skip=CKV2_AZURE_40:Shared Key is needed because the lab identity cannot assign data plane roles
  #checkov:skip=CKV_AZURE_33:The lab does not use queues
  name                     = "st${var.prefix}${random_string.suffix.result}"
  resource_group_name      = data.azurerm_resource_group.lab.name
  location                 = local.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  min_tls_version          = "TLS1_2"

  # Fix for CKV_AZURE_190 and CKV2_AZURE_47: no anonymous blob access.
  allow_nested_items_to_be_public = false

  # Fix for CKV2_AZURE_41: state Shared Key use explicitly and make SAS tokens expire after one day.
  shared_access_key_enabled = true
  sas_policy {
    expiration_period = "01.00:00:00"
  }

  # Fix for CKV2_AZURE_38: deleted blobs and containers can be recovered for 7 days.
  blob_properties {
    delete_retention_policy {
      days = 7
    }
    container_delete_retention_policy {
      days = 7
    }
  }

  tags = local.tags
}
