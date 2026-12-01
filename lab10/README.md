# Lab 10 Capstone: team AKS platform

One repository for a team of 3 or 4 peers plus a facilitator.

```
infra/
  versions.tf  providers.tf  variables.tf  core.tf  outputs.tf   shared, owner: facilitator
  component-<name>.tf                                            one file per peer
docs/components/<name>.md                                        one file per peer
templates/component-example.tf                                   starting point for a component
solution/                                                        complete example of every component
.github/workflows/terraform.yml  verify.yml  destroy.yml         shared, owner: facilitator
```

## Team flow

1. The facilitator creates the repository, adds the peers as collaborators, stores the secrets, and merges the core. The pipeline creates the AKS cluster.
2. Each peer creates a branch `feature/<name>`, copies the template to `infra/component-<name>.tf`, and opens a pull request.
3. The pipeline posts the plan on the pull request. A code owner (the peer of that component or the facilitator) reviews and approves.
4. Pull requests are merged in any order. After every merge, the pipeline applies the change after approval.
5. After every successful run on main, `verify.yml` writes a read-only kubectl report to the run summary, so every peer can check the platform without Azure credentials.
6. At the end, the facilitator runs the destroy workflow.

The lab documents "Lab 10 - Capstone: Team AKS Platform" (peers) and "Lab 10 - Facilitator Guide" describe every step.

## Why merges never conflict

- Each peer only adds new files. Shared files are owned by the facilitator.
- Every name starts with the component name, so two components never declare the same variable, local, resource, or output.
- Every variable has a default, so no shared tfvars file changes.
- Components reference only the core, never another component.
- Kubernetes objects live in a namespace per component.

| Component | Owner | Creates |
|---|---|---|
| web | peer 1 | namespace, deployment, LoadBalancer service |
| storage | peer 2 | storage account, blob container, ConfigMap |
| monitoring | peer 3 | Log Analytics workspace, diagnostic setting for AKS |
| quota | peer 4 | sandbox namespace, ResourceQuota, LimitRange, ConfigMap |
