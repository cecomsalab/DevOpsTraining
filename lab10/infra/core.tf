# Core platform: one small AKS cluster shared by all components.
# Shared file. Owner: facilitator. Merged first, before any component.

data "azurerm_resource_group" "team" {
  name = var.resource_group_name
}

resource "random_string" "suffix" {
  length  = 5
  upper   = false
  special = false
}

locals {
  core_name = "${var.prefix}-cap"
  location  = data.azurerm_resource_group.team.location
  tags = {
    course     = "devops"
    lab        = "10"
    team       = var.team_name
    managed_by = "terraform"
  }
}

resource "azurerm_kubernetes_cluster" "main" {
  name                = "aks-${local.core_name}"
  location            = local.location
  resource_group_name = data.azurerm_resource_group.team.name
  dns_prefix          = "aks-${var.prefix}-${random_string.suffix.result}"
  sku_tier            = "Free"

  default_node_pool {
    name                        = "system"
    vm_size                     = var.node_vm_size
    node_count                  = var.node_count
    temporary_name_for_rotation = "systemtmp"

    upgrade_settings {
      max_surge = "10%"
    }
  }

  # Classic node pools (no automatic node provisioning).
  node_provisioning_profile {
    mode = "Manual"
  }

  # The cluster manages its own identity and its own virtual network.
  # A custom virtual network would need a role assignment, which the lab identity cannot create.
  identity {
    type = "SystemAssigned"
  }

  network_profile {
    network_plugin      = "azure"
    network_plugin_mode = "overlay"
  }

  tags = local.tags
}
