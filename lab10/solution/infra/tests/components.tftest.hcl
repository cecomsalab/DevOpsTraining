# Offline check of the core and all components with mocked providers.
# Run with: terraform init -backend=false && terraform test

mock_provider "azurerm" {
  mock_data "azurerm_resource_group" {
    defaults = {
      location = "southcentralus"
    }
  }

  mock_resource "azurerm_kubernetes_cluster" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test-usa/providers/Microsoft.ContainerService/managedClusters/aks-test"
      kube_config = [{
        host                   = "https://aks-test.example.com:443"
        client_certificate     = "dGVzdA=="
        client_key             = "dGVzdA=="
        cluster_ca_certificate = "dGVzdA=="
      }]
    }
  }

  mock_resource "azurerm_storage_account" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test-usa/providers/Microsoft.Storage/storageAccounts/sttest"
    }
  }

  mock_resource "azurerm_log_analytics_workspace" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test-usa/providers/Microsoft.OperationalInsights/workspaces/log-test"
    }
  }
}

mock_provider "kubernetes" {}

variables {
  resource_group_name = "rg-test-usa"
  prefix              = "team01"
}

run "everything_enabled" {
  command = apply

  assert {
    condition     = azurerm_kubernetes_cluster.main.name == "aks-team01-cap"
    error_message = "Unexpected cluster name."
  }
}

run "every_component_can_be_disabled" {
  command = plan

  variables {
    web_enabled        = false
    storage_enabled    = false
    monitoring_enabled = false
    quota_enabled      = false
  }

  assert {
    condition     = length(kubernetes_namespace_v1.web) + length(azurerm_storage_account.storage) + length(azurerm_log_analytics_workspace.monitoring) + length(kubernetes_namespace_v1.quota) == 0
    error_message = "Disabled components must not create resources."
  }
}
