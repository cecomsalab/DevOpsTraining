## Component

- Name:
- Owner:

## Checklist (rules that keep merges conflict free)

- [ ] Only new files: `infra/component-<name>.tf` and `docs/components/<name>.md`
- [ ] Every variable, local, resource, and output name starts with `<name>`
- [ ] Every variable has a default value (no change to shared tfvars)
- [ ] The component uses only core values (`local.location`, `local.tags`, `data.azurerm_resource_group.team`, `azurerm_kubernetes_cluster.main`, `random_string.suffix`)
- [ ] Kubernetes objects live in the component's own namespace
- [ ] `<name>_enabled = false` removes every resource of the component
- [ ] The plan comment shows only resources of this component
