# TFLint configuration. Run "tflint --init" once to download the plugin.
config {
  call_module_type = "local"
}

plugin "terraform" {
  enabled = true
  preset  = "recommended"
}

plugin "azurerm" {
  enabled = true
  version = "0.33.0"
  source  = "github.com/terraform-linters/tflint-ruleset-azurerm"
}

# Every variable and output must have a description.
rule "terraform_documented_variables" {
  enabled = true
}

rule "terraform_documented_outputs" {
  enabled = true
}

# Names use snake_case.
rule "terraform_naming_convention" {
  enabled = true
}

# Lab resources are destroyed at the end of the lab, so prevent_destroy is not wanted here.
rule "azurerm_resources_missing_prevent_destroy" {
  enabled = false
}
