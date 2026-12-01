# Shared file. Owner: facilitator. Component outputs live in each component file.

output "aks_name" {
  description = "Name of the AKS cluster."
  value       = azurerm_kubernetes_cluster.main.name
}

output "aks_node_resource_group" {
  description = "Resource group that AKS creates for the nodes (MC_...)."
  value       = azurerm_kubernetes_cluster.main.node_resource_group
}

output "get_credentials_command" {
  description = "Command that downloads the kubeconfig for kubectl."
  value       = "az aks get-credentials --resource-group ${data.azurerm_resource_group.team.name} --name ${azurerm_kubernetes_cluster.main.name}"
}
