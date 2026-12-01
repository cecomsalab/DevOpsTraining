# Lab 08 Azure DevOps Pipelines

- `azure-pipelines.yml` stages Plan and Apply (deployment job on environment `lab08-dev`).
- `pipelines/templates/terraform-install.yml` step template that installs Terraform.
- `azure-pipelines-destroy.yml` manual cleanup pipeline.

Required in the Azure DevOps project:

- Service connection `sc-azure-lab08` (Azure Resource Manager, service principal with secret).
- Variable group `lab08-terraform` with RESOURCE_GROUP, PREFIX, TF_STATE_ACCOUNT.
- Environment `lab08-dev` with an approval check.
- Branch policy on main with build validation (pull request validation).
