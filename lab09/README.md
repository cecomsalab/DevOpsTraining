# Lab 09 DevSecOps for IaC

- `infra/` starting code with security findings to fix.
- `.github/workflows/security.yml` TFLint, terraform test, and Checkov with results in Code scanning.
- `.github/dependabot.yml` weekly update pull requests for actions and providers.
- `optional/keyvault.tf` Key Vault with a generated password (the password ends up in the state).
- `optional/keyvault-ephemeral.tf` the same Key Vault with an ephemeral password and the write-only argument `value_wo` (nothing in the state).
- `solution/infra/` code with the fixes and the documented exceptions.
