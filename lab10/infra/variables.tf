# Shared file. Owner: facilitator. Component variables live in each component file.

variable "resource_group_name" {
  description = "Existing resource group used by the team (the repository owner's group)."
  type        = string
}

variable "prefix" {
  description = "Short lowercase team name used in resource names."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]{3,10}$", var.prefix))
    error_message = "The prefix must be 3 to 10 lowercase letters or numbers."
  }
}

variable "team_name" {
  description = "Team name added as a tag to every Azure resource."
  type        = string
  default     = "capstone"
}

variable "node_vm_size" {
  description = "VM size of the system node pool. B-series sizes are not supported for system node pools."
  type        = string
  default     = "Standard_D2as_v5"
}

variable "node_count" {
  description = "Number of nodes. One node keeps the lab cost low (not a production setting)."
  type        = number
  default     = 1
}
