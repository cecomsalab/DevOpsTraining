# Lab 09 - DevSecOps for Infrastructure as Code

**Estimated timing:** 120 minutes

## Prerequisites

- Completion of **Lab 07 - Terraform CI-CD with GitHub Actions**: the values file **~/.devops-lab-values.env** exists and the GitHub CLI is signed in.
- The state storage account from Lab 05.
- One of the following terminals:
  - **Bash**: **Terminal** on macOS, a Linux shell, or **Git Bash** on Windows.
  - **PowerShell**: **Windows PowerShell 5.1** or **PowerShell 7** on Windows. **Git Bash** must also be installed (Lab 02A), because one shared script runs only in Bash.
- The lab files folders **labfiles/lab09** and **labfiles/shared**.

## Objectives

This lab covers the following objectives:

- Run linting, unit tests, and a security scan as parallel pull request checks
- Read security findings in the workflow log and in Code scanning
- Write a unit test first and then fix the code (terraform test with a mocked provider)
- Fix security findings and document accepted risks with skip comments
- Require all checks with a ruleset
- Use secret scanning with push protection and Dependabot version updates
- Optionally keep a generated password out of the Terraform state with an ephemeral resource

The repository starts with working Terraform code (a virtual network, two subnets, and a storage account) that has **12** Checkov findings. The workflow **security** runs three jobs in parallel on every pull request: **Lint (TFLint)**, **Unit tests (terraform test)**, and **Security scan (Checkov)**. The workflows **terraform-ci**, **terraform-cd**, and **terraform-destroy** are the same as in Lab 07, with the state key **lab09.tfstate**.

## Choose your shell

The **git**, **gh**, **terraform**, and **az** commands are the same in every shell. When the commands differ, each step shows a **Bash** block and a **PowerShell** block. Run only the block for your shell, and use the same shell for the whole lab.

| Action | Bash (macOS, Linux, Git Bash) | PowerShell (Windows) |
|---|---|---|
| Copy a file or folder | `cp -r source target` | `Copy-Item -Recurse -Force source target` |
| Delete a folder | `rm -rf folder` | `Remove-Item -Recurse -Force folder` |
| Load the values file | `source ~/.devops-lab-values.env` | See Exercise 1, Task 1 |
| Read an environment variable | `$TF_STATE_ACCOUNT` | `$env:TF_STATE_ACCOUNT` |
| Search a file | `grep 'text' file` | `Select-String 'text' file` |
| Run two commands in a row | `command1 && command2` | Run each command on its own line |

> [!IMPORTANT]
> Values loaded from the values file exist only in the current terminal. If the terminal is closed, load the file again before continuing.

## Exercise 1: Create the repository

The exercise consists of the following tasks:

- Task 1: Prepare the repository and its settings
- Task 2: Push the code and deploy the baseline

### Task 1: Prepare the repository and its settings

1. Copy the lab files without the solution folder. Replace **\<path-to\>** with the location of the lab files:

    **Bash**

    ```bash
    mkdir -p ~/source
    cp -r <path-to>/labfiles/lab09 ~/source/devops-lab09
    cd ~/source/devops-lab09
    rm -rf solution
    ```

    **PowerShell**

    ```powershell
    New-Item -ItemType Directory -Force -Path "$HOME/source" | Out-Null
    Copy-Item -Recurse -Force <path-to>/labfiles/lab09 "$HOME/source/devops-lab09"
    Set-Location "$HOME/source/devops-lab09"
    Remove-Item -Recurse -Force solution
    ```

2. Create the first commit. These commands are the same in both shells:

    ```bash
    git init -b main
    git add .
    git commit -m "Add lab 09 files"
    ```

3. Create the public repository without pushing:

    ```bash
    gh repo create devops-lab09 --public --source=. --remote=origin
    ```

4. Store the secrets and variables of the repository with the shared script:

    **Bash**

    ```bash
    source ~/.devops-lab-values.env
    export REPO="$(gh api user -q .login)/devops-lab09"
    bash <path-to>/labfiles/shared/gh-set-lab-values.sh
    ```

    **PowerShell**: the shared script runs only in Bash, so PowerShell starts it with Git Bash. Replace **\<path-to\>** with the location of the lab files, written with forward slashes (for example **C:/labs**):

    ```powershell
    $REPO = "$(gh api user -q .login)/devops-lab09"
    & "C:\Program Files\Git\bin\bash.exe" -c "source ~/.devops-lab-values.env && export REPO=$REPO && bash '<path-to>/labfiles/shared/gh-set-lab-values.sh'"
    ```

5. **PowerShell only**: load the values file into the current terminal, so that later steps can read **$env:TF_STATE_ACCOUNT**:

    ```powershell
    Get-Content "$HOME/.devops-lab-values.env" | ForEach-Object {
      if ($_ -match '^\s*(export\s+)?([A-Za-z_][A-Za-z0-9_]*)=(.*)$') {
        Set-Item -Path "env:$($Matches[2])" -Value $Matches[3].Trim().Trim('"').Trim("'")
      }
    }
    $env:TF_STATE_ACCOUNT
    ```

    > [!NOTE]
    > This is the PowerShell counterpart of **source ~/.devops-lab-values.env**. It reads every **NAME=value** line of the file and sets it as an environment variable of the current terminal.

6. Create the **dev** environment with your own user as required reviewer and the deployment branch **main**, exactly as in Lab 07 (Exercise 1, Task 4).

### Task 2: Push the code and deploy the baseline

1. Push the main branch:

    ```bash
    git push -u origin main
    ```

2. On the **Actions** tab, note the two runs started by the push: **security** and **terraform-cd**.

3. In the run of **terraform-cd**, approve the **dev** deployment and wait for the apply. The baseline infrastructure now exists, as in a real project that adds security checks to existing code.

## Exercise 2: Review the findings

The exercise consists of the following tasks:

- Task 1: Read the results of the three jobs
- Task 2: Read the alerts in Code scanning

### Task 1: Read the results of the three jobs

1. Open **.github/workflows/security.yml** and note the three jobs, which have no **needs** and therefore run in parallel. Only the job **checkov** has the permission **security-events: write**.

2. Open the run of **security** and verify the results:

    - **Lint (TFLint)** succeeds. The rules come from **infra/.tflint.hcl**: the recommended preset, the azurerm ruleset, documented variables and outputs, and naming conventions.
    - **Unit tests (terraform test)** succeeds with **4 passed**. The tests in **infra/tests/main.tftest.hcl** use a mocked provider, so no Azure credentials are needed.
    - **Security scan (Checkov)** fails with **Passed checks: 6, Failed checks: 12**.

3. In the log of the step **Scan the infra folder**, find the check **CKV2_AZURE_31** (a subnet without a network security group) and note that it fails once for each subnet, **this["web"]** and **this["data"]**.

### Task 2: Read the alerts in Code scanning

1. Select the **Security** tab and then **Code scanning**. Note the 12 open alerts with the tool **checkov**.

2. Open the alert for **CKV2_AZURE_38** (soft delete on the storage account) and note the file, the line, and the description.

3. Sort the findings into the following three groups. The solution of the lab follows the same grouping:

    - **Fix in code** (6 findings): CKV2_AZURE_31 (twice), CKV_AZURE_190 and CKV2_AZURE_47 (anonymous blob access), CKV2_AZURE_41 (SAS expiration), CKV2_AZURE_38 (soft delete).
    - **Accept for the lab with a reason** (6 findings): CKV_AZURE_206 (LRS), CKV_AZURE_59 (public network access), CKV2_AZURE_33 (private endpoint), CKV2_AZURE_1 (customer managed key), CKV2_AZURE_40 (Shared Key), CKV_AZURE_33 (queue logging).
    - Each accepted risk is documented in the code next to the resource, so that reviewers see it.

    > [!NOTE]
    > SARIF (Static Analysis Results Interchange Format) is the standard file format that Code scanning reads. Every scanner that writes SARIF (Checkov, TFLint, Trivy, CodeQL) shows its results in the same place.

## Exercise 3: Require the checks

The exercise consists of the following tasks:

- Task 1: Create a ruleset with four required checks

### Task 1: Create a ruleset with four required checks

1. Open **Settings** > **Rules** > **Rulesets** > **New ruleset** > **New branch ruleset** and configure it as in Lab 07: name **protect-main**, **Active**, target the default branch, restrict deletions, block force pushes, and require a pull request with 0 approvals.

2. Select **Require status checks to pass** and add the following four checks:

    - **Validate and plan**
    - **Lint (TFLint)**
    - **Unit tests (terraform test)**
    - **Security scan (Checkov)**

3. Select **Create**.

## Exercise 4: Fix the findings with a pull request

The exercise consists of the following tasks:

- Task 1: Write a failing unit test
- Task 2: Add the network security groups
- Task 3: Harden the storage account
- Task 4: Document the accepted risks
- Task 5: Run the checks locally and open the pull request

### Task 1: Write a failing unit test

1. Create a branch:

    ```bash
    git switch -c fix-findings
    ```

2. Add the following test at the end of **infra/tests/main.tftest.hcl**:

    ```hcl
    run "every_subnet_has_a_network_security_group" {
      command = plan

      assert {
        condition     = length(azurerm_subnet_network_security_group_association.this) == length(var.subnets)
        error_message = "Every subnet must be associated with a network security group."
      }
    }
    ```

3. Run the tests and verify that the new test fails, because the resource does not exist yet. These commands are the same in both shells:

    ```bash
    cd infra
    terraform init -backend=false -input=false
    terraform test
    ```

    > [!NOTE]
    > Writing the test before the code (test first) proves that the test can fail. A test that never fails protects nothing.

### Task 2: Add the network security groups

1. In **infra/main.tf**, add the following resources after the subnet resource. Both use the same for_each as the subnets, so every new subnet gets its own network security group automatically:

    ```hcl
    resource "azurerm_network_security_group" "this" {
      for_each = var.subnets

      name                = "nsg-${local.name}-${each.key}"
      location            = local.location
      resource_group_name = data.azurerm_resource_group.lab.name
      tags                = local.tags
    }

    resource "azurerm_subnet_network_security_group_association" "this" {
      for_each = var.subnets

      subnet_id                 = azurerm_subnet.this[each.key].id
      network_security_group_id = azurerm_network_security_group.this[each.key].id
    }
    ```

2. Run the tests again and verify **5 passed**:

    ```bash
    terraform test
    ```

### Task 3: Harden the storage account

1. In the **azurerm_storage_account.main** resource, add the following arguments before the tags:

    ```hcl
      # CKV_AZURE_190 and CKV2_AZURE_47: no anonymous blob access.
      allow_nested_items_to_be_public = false

      # CKV2_AZURE_41: Shared Key stays on; SAS tokens expire after one day.
      shared_access_key_enabled = true
      sas_policy {
        expiration_period = "01.00:00:00"
      }

      # CKV2_AZURE_38: deleted blobs and containers can be recovered for 7 days.
      blob_properties {
        delete_retention_policy {
          days = 7
        }
        container_delete_retention_policy {
          days = 7
        }
      }
    ```

### Task 4: Document the accepted risks

1. Add the following comments as the first lines inside the **azurerm_storage_account.main** block. Checkov reads them as skips with a reason:

    ```hcl
      #checkov:skip=CKV_AZURE_206:LRS keeps the lab cost low
      #checkov:skip=CKV_AZURE_59:The pipeline runner reaches the account over the internet
      #checkov:skip=CKV2_AZURE_33:Private endpoints add cost and DNS work outside the lab scope
      #checkov:skip=CKV2_AZURE_1:Customer managed keys need a role assignment the lab identity cannot create
      #checkov:skip=CKV2_AZURE_40:Shared Key is needed because the lab identity cannot assign data plane roles
      #checkov:skip=CKV_AZURE_33:The lab does not use queues
    ```

    > [!IMPORTANT]
    > A skip without a reason hides a risk. A skip with a reason is a documented decision that reviewers can challenge in the pull request.

### Task 5: Run the checks locally and open the pull request

1. Format the code and run the tests. You are still in the **infra** folder:

    ```bash
    terraform fmt -recursive
    terraform validate
    terraform test
    ```

2. Optionally, install and run the two scanners locally: TFLint from https://github.com/terraform-linters/tflint, and Checkov with Python and **pipx**. These commands are the same in both shells:

    ```bash
    tflint --init
    tflint -f compact
    pipx install checkov
    checkov -d . --framework terraform --quiet --compact
    ```

3. Verify the expected Checkov result: **Passed checks: 20, Failed checks: 0, Skipped checks: 6**.

4. Return to the repository folder, commit, push, and open the pull request:

    ```bash
    cd ..
    git add infra
    git commit -m "Fix security findings"
    git push -u origin fix-findings
    gh pr create --fill
    ```

5. Wait for the four checks and verify that all of them pass. Review the plan comment: **4 to add** (two network security groups and two associations) and **1 to change** (the storage account, updated in place).

6. Merge the pull request, approve the **dev** deployment of **terraform-cd**, and update the local main branch:

    ```bash
    gh pr merge --squash --delete-branch
    git switch main
    git pull
    ```

7. Select **Security** > **Code scanning** and verify that the alerts of the fixed findings are closed after the scan of main.

## Exercise 5: Block a quality issue

The exercise consists of the following tasks:

- Task 1: Open a pull request that fails the lint check

### Task 1: Open a pull request that fails the lint check

1. Create a branch:

    ```bash
    git switch -c lint-test
    ```

2. Add an unused variable without a description at the end of **infra/variables.tf**, and save the file:

    ```hcl
    variable "owner" {
      type = string
    }
    ```

3. Commit, push, and open a pull request:

    ```bash
    git commit -am "Add owner variable"
    git push -u origin lint-test
    gh pr create --fill
    ```

4. Verify that **Lint (TFLint)** fails with two issues: **terraform_documented_variables** (no description) and **terraform_unused_declarations** (never used). Note that **Validate and plan** also fails, because the variable has no value. The merge is blocked.

5. Close the pull request:

    ```bash
    gh pr close lint-test --delete-branch
    git switch main
    ```

## Exercise 6: Use secret scanning and push protection

The exercise consists of the following tasks:

- Task 1: Verify the settings
- Task 2: Try to push a fake secret

### Task 1: Verify the settings

1. Open **Settings** > **Advanced Security** (named **Code security** in older layouts).

2. Under **Secret Protection**, verify that **Push protection** is enabled. Enable it if needed. Secret scanning and push protection are free for public repositories.

### Task 2: Try to push a fake secret

1. Create a branch:

    ```bash
    git switch -c secret-test
    ```

2. Create a file with a storage connection string. The account key is random text, not a real key:

    **Bash** (the key is generated by **openssl**)

    ```bash
    echo "DefaultEndpointsProtocol=https;AccountName=stfakelab09;AccountKey=$(openssl rand -base64 64 | tr -d '\n');EndpointSuffix=core.windows.net" > app.config
    ```

    **PowerShell** (the key is generated by .NET)

    ```powershell
    $bytes = New-Object byte[] 64
    [System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
    $key = [Convert]::ToBase64String($bytes)
    Set-Content -Path app.config -Value "DefaultEndpointsProtocol=https;AccountName=stfakelab09;AccountKey=$key;EndpointSuffix=core.windows.net"
    ```

3. Commit the file and try to push it:

    ```bash
    git add app.config
    git commit -m "Add app config"
    git push -u origin secret-test
    ```

4. Note that the push is rejected with **GH013: Repository rule violations found** and **Push cannot contain secrets**, with the secret type, the file, and the commit. The secret never reaches GitHub.

5. Remove the commit and the file, and delete the branch:

    ```bash
    git reset --hard HEAD~1
    git switch main
    git branch -D secret-test
    ```

    > [!NOTE]
    > If the push is accepted (the detection depends on the patterns of the secret type), the fake key exposes nothing. Delete the remote branch with **git push origin --delete secret-test** and review **Security** > **Secret scanning**.

    > [!IMPORTANT]
    > Push protection is the last line of defense. A real secret that was pushed must be rotated immediately, even after the commit is removed, because clones and forks may already contain it.

## Exercise 7: Review Dependabot

The exercise consists of the following tasks:

- Task 1: Review the Dependabot configuration

### Task 1: Review the Dependabot configuration

1. Open **.github/dependabot.yml** and note the two ecosystems: **github-actions** (the versions after **@** in the workflows) and **terraform** (the provider versions in **infra**), with a weekly schedule and one group for all providers.

2. Select **Insights** > **Dependency graph** > **Dependabot** and note the last check of each ecosystem. Select **Check for updates** next to the terraform entry.

3. Select the **Pull requests** tab. If Dependabot found newer versions, review its pull request: the description, the release notes, and the four checks that ran on it.

    > [!NOTE]
    > A Dependabot pull request goes through the same checks and the same plan comment as any other change. The required checks make automatic updates safe to review.

## Exercise 8 (optional): Keep a password out of the state

The exercise consists of the following tasks:

- Task 1: Add a Key Vault with a generated password
- Task 2: Find the password in the state
- Task 3: Switch to an ephemeral password

> [!NOTE]
> This exercise takes about 25 minutes. The Key Vault uses access policies, because the lab identity cannot create role assignments.

### Task 1: Add a Key Vault with a generated password

1. Create a branch and copy the optional file into **infra**:

    **Bash**

    ```bash
    git switch -c add-keyvault
    cp optional/keyvault.tf infra/keyvault.tf
    ```

    **PowerShell**

    ```powershell
    git switch -c add-keyvault
    Copy-Item optional/keyvault.tf infra/keyvault.tf
    ```

2. Review **infra/keyvault.tf**: **random_password.app**, the Key Vault with an access policy for the identity that runs Terraform (**data.azurerm_client_config.current**), the secret with a content type and an expiration date, and the sensitive output **app_password**.

3. Commit, push, and open a pull request. In the plan comment, note that the password shows as **(sensitive value)**:

    ```bash
    git add infra/keyvault.tf
    git commit -m "Add Key Vault"
    git push -u origin add-keyvault
    gh pr create --fill
    ```

4. Merge the pull request, approve the deployment, and update the local main branch.

### Task 2: Find the password in the state

1. Download the state file and search for the **result** attributes. In a new terminal, load the values file first (**source ~/.devops-lab-values.env** in Bash, or Exercise 1, Task 1, step 5 in PowerShell) to set **TF_STATE_ACCOUNT**:

    **Bash**

    ```bash
    az storage blob download --account-name $TF_STATE_ACCOUNT --container-name tfstate --name lab09.tfstate --file ~/lab09.tfstate --auth-mode key -o none
    grep '"result"' ~/lab09.tfstate
    ```

    **PowerShell**

    ```powershell
    az storage blob download --account-name $env:TF_STATE_ACCOUNT --container-name tfstate --name lab09.tfstate --file "$HOME/lab09.tfstate" --auth-mode key -o none
    Select-String '"result"' "$HOME/lab09.tfstate"
    ```

2. Note the two lines: the storage account suffix and the **password in clear text**. Sensitive values are hidden in the plan and in the log, but not in the state.

3. Delete the local copy:

    **Bash**

    ```bash
    rm ~/lab09.tfstate
    ```

    **PowerShell**

    ```powershell
    Remove-Item "$HOME/lab09.tfstate"
    ```

### Task 3: Switch to an ephemeral password

1. Create a branch and replace the Key Vault file with the ephemeral version:

    **Bash**

    ```bash
    git switch main
    git pull
    git switch -c ephemeral-password
    cp optional/keyvault-ephemeral.tf infra/keyvault.tf
    ```

    **PowerShell**

    ```powershell
    git switch main
    git pull
    git switch -c ephemeral-password
    Copy-Item -Force optional/keyvault-ephemeral.tf infra/keyvault.tf
    ```

2. Review the differences: **ephemeral "random_password"** instead of **resource**, **value_wo** and **value_wo_version** instead of **value** on the secret, and no password output.

3. Commit, push, open a pull request, and review the plan: **random_password.app** is destroyed and the secret changes. Merge, approve, and apply.

4. Download the state again and verify that only the suffix **result** remains:

    **Bash**

    ```bash
    az storage blob download --account-name $TF_STATE_ACCOUNT --container-name tfstate --name lab09.tfstate --file ~/lab09.tfstate --auth-mode key -o none
    grep '"result"' ~/lab09.tfstate
    rm ~/lab09.tfstate
    ```

    **PowerShell**

    ```powershell
    az storage blob download --account-name $env:TF_STATE_ACCOUNT --container-name tfstate --name lab09.tfstate --file "$HOME/lab09.tfstate" --auth-mode key -o none
    Select-String '"result"' "$HOME/lab09.tfstate"
    Remove-Item "$HOME/lab09.tfstate"
    ```

5. List the versions of the state blob. Blob versioning still keeps the earlier versions, which contain the old password:

    **Bash**

    ```bash
    az storage blob list --account-name $TF_STATE_ACCOUNT --container-name tfstate --include v --auth-mode key --query "[?name=='lab09.tfstate'].{version:versionId, current:isCurrentVersion}" -o table
    ```

    **PowerShell**

    ```powershell
    az storage blob list --account-name $env:TF_STATE_ACCOUNT --container-name tfstate --include v --auth-mode key --query "[?name=='lab09.tfstate'].{version:versionId, current:isCurrentVersion}" -o table
    ```

    > [!IMPORTANT]
    > A secret that was ever stored in the state is exposed to everyone who can read the state history. Rotate it: set **value_wo_version = 2** in a new pull request, so that a new password is generated and sent to Key Vault.

## Exercise 9: Clean up

The exercise consists of the following tasks:

- Task 1: Destroy the resources and remove the secrets

### Task 1: Destroy the resources and remove the secrets

1. Run **terraform-destroy** from the **Actions** tab with **destroy** in the **confirm** box, approve the **dev** deployment, and wait for the job to finish.

2. Verify that no resource with the tag **lab=09** remains. Replace **student01** with the student name. This command is the same in both shells:

    ```bash
    az resource list --resource-group rg-student01-usa --query "[?tags.lab=='09'].name" -o tsv
    ```

3. Delete the secrets of the repository:

    **Bash**

    ```bash
    for s in AZURE_CLIENT_ID AZURE_CLIENT_SECRET AZURE_TENANT_ID AZURE_SUBSCRIPTION_ID; do gh secret delete "$s"; done
    ```

    **PowerShell**

    ```powershell
    foreach ($s in "AZURE_CLIENT_ID", "AZURE_CLIENT_SECRET", "AZURE_TENANT_ID", "AZURE_SUBSCRIPTION_ID") { gh secret delete $s }
    ```

    > [!NOTE]
    > If Exercise 8 was completed, the Key Vault stays in the soft-deleted state for 7 days, because purge protection is enabled. A soft-deleted vault has no cost, and its random name does not block later labs.

## Review

The following table summarizes the layers of checks built in this lab.

| Layer | Tool | Finds |
|---|---|---|
| Format and syntax | `terraform fmt`, `terraform validate` | Formatting, invalid references |
| Lint | TFLint with the azurerm ruleset | Unused or undocumented code, invalid values |
| Unit tests | `terraform test` with `mock_provider` | Broken rules of the own design |
| Security scan | Checkov with SARIF upload | Insecure settings, missing protections |
| Secrets | Secret scanning and push protection | Credentials in commits |
| Dependencies | Dependabot version updates | Outdated actions and providers |
| State | Ephemeral values and `value_wo` | Secrets written to the state |
