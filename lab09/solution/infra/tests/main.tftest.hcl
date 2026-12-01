# Unit tests with a mocked azurerm provider: no Azure sign-in, no cost.
# Run with: terraform init -backend=false && terraform test

mock_provider "azurerm" {
  mock_data "azurerm_resource_group" {
    defaults = {
      location = "southcentralus"
    }
  }

  # Mocked IDs are random text by default. Resources that parse IDs need a valid shape.
  mock_resource "azurerm_subnet" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test-usa/providers/Microsoft.Network/virtualNetworks/vnet-test/subnets/snet-test"
    }
  }

  # Used by the optional Key Vault exercise.
  mock_data "azurerm_client_config" {
    defaults = {
      tenant_id = "00000000-0000-0000-0000-000000000001"
      object_id = "00000000-0000-0000-0000-000000000002"
    }
  }

  mock_resource "azurerm_key_vault" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test-usa/providers/Microsoft.KeyVault/vaults/kv-test"
    }
  }

  mock_resource "azurerm_network_security_group" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test-usa/providers/Microsoft.Network/networkSecurityGroups/nsg-test"
    }
  }
}

variables {
  resource_group_name = "rg-test-usa"
  prefix              = "test01"
}

run "subnets_come_from_the_address_space" {
  command = plan

  assert {
    condition     = azurerm_subnet.this["web"].address_prefixes[0] == "10.60.1.0/24"
    error_message = "The web subnet must be 10.60.1.0/24."
  }

  assert {
    condition     = azurerm_subnet.this["data"].address_prefixes[0] == "10.60.2.0/24"
    error_message = "The data subnet must be 10.60.2.0/24."
  }
}

run "names_follow_the_convention" {
  command = apply

  assert {
    condition     = azurerm_virtual_network.main.name == "vnet-test01-lab09"
    error_message = "The virtual network name must be vnet-<prefix>-lab09."
  }

  assert {
    condition     = startswith(azurerm_storage_account.main.name, "sttest01") && length(azurerm_storage_account.main.name) <= 24
    error_message = "The storage account name must start with st<prefix> and have 24 characters or fewer."
  }
}

run "tags_are_applied" {
  command = plan

  assert {
    condition     = azurerm_virtual_network.main.tags["managed_by"] == "terraform"
    error_message = "Every resource must have the managed_by tag."
  }
}

run "invalid_prefix_is_rejected" {
  command = plan

  variables {
    prefix = "Bad_Prefix"
  }

  expect_failures = [var.prefix]
}

run "every_subnet_has_a_network_security_group" {
  command = plan

  assert {
    condition     = length(azurerm_subnet_network_security_group_association.this) == length(var.subnets)
    error_message = "Every subnet must be associated with a network security group."
  }
}
