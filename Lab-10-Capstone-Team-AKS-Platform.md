# Lab 10 - Capstone: Team AKS Platform

**Estimated timing:** 90 minutes

## Prerequisites

- Facilitator environment with settings from **Labs 05, 07 and 09**. Repository preparation based on **Lab 10 Facilitator - Staging**
- Terraform, Git, the GitHub CLI, and Visual Studio Code installed and signed in.
- One of the following terminals:
  - **Bash**: **Terminal** on macOS, a Linux shell, or **Git Bash** on Windows.
  - **PowerShell**: **Windows PowerShell 5.1** or **PowerShell 7** on Windows.
- An invitation to the team repository. The hosting environments includes the credentials required by the pipeline.

## Objectives

This lab covers the following objectives:

- Work in one shared repository with one Terraform state and one pipeline
- Build an optional component in its own file (avoid conflicts with the components of other peers)
- Review the pull request of a peer with the plan comment and the checklist
- Merge in any order and follow the apply through the environment approval
- Verify the platform with the read-only kubectl report
- Prove that a component can be removed without affecting the others

A team of three or four peers and a facilitator builds one small Azure Kubernetes Service (AKS) platform. The hosting owns the core: the AKS cluster, the providers, the pipeline, and the secrets. Each peer owns one component in one new file. The components follow six rules, so the pull requests can be merged and applied in any order, and the result is always the same.

## Choose your shell

The **git**, **gh**, and **terraform** commands are the same in every shell. When the commands differ, each step shows a **Bash** block and a **PowerShell** block. Run only the block for your shell.

| Action | Bash (macOS, Linux, Git Bash) | PowerShell (Windows) |
|---|---|---|
| Home folder in a path | `~/source` | `"$HOME/source"` |
| Copy a file | `cp source target` | `Copy-Item source target` |
| Search a file | `grep -n text file` | `Select-String -CaseSensitive text file` |
| Delete a folder | `rm -rf folder` | `Remove-Item -Recurse -Force folder` |
| Run two commands in a row | `command1 && command2` | Run each command on its own line |

> [!NOTE]
> Replace every **\<name\>** in the commands with the component name, without the angle brackets. In PowerShell, a command that still contains **<** or **>** can fail or write to a file, because PowerShell reserves these characters.

## Team roles

The facilitator assigns one component to each peer. With three peers, the fourth component is optional or added by the facilitator from the solution.

| Role | Owns | Creates |
|---|---|---|
| Facilitator | Shared files and settings | Repository, secrets, environment, ruleset, core (AKS cluster) |
| Peer 1: web | component-web.tf, web.md | Namespace, deployment, LoadBalancer service |
| Peer 2: storage | component-storage.tf, storage.md | Storage account, blob container, ConfigMap |
| Peer 3: monitoring | component-monitoring.tf, monitoring.md | Log Analytics workspace, diagnostic setting |
| Peer 4: quota | component-quota.tf, quota.md | Sandbox namespace, ResourceQuota, LimitRange, ConfigMap |

## The six rules

- **One new file per component**: **infra/component-\<name\>.tf** and **docs/components/\<name\>.md**. Shared files are never edited.
- **Every name starts with the component name**: variables, locals, resources, and outputs, for example **web_enabled** and **kubernetes_service_v1.web**.
- **Every variable has a default value**, so no shared values file changes.
- **Only core values are used**: **local.location**, **local.tags**, **local.core_name**, **data.azurerm_resource_group.team**, **azurerm_kubernetes_cluster.main**, and **random_string.suffix**.
- **No reference to another component**, so any subset of components is valid.
- **Kubernetes objects live in the component's own namespace**.

## Exercise 1: Join the team repository

The exercise consists of the following tasks:

- Task 1: Accept the invitation and clone the repository
- Task 2: Review the shared files
- Task 3: Read the platform report

### Task 1: Accept the invitation and clone the repository

1. Open the invitation e-mail or **https://github.com/notifications** and select **Accept invitation** for the team repository.

2. Clone the repository and open it in Visual Studio Code. Replace **\<facilitator-user\>** with the GitHub user name of the facilitator:

    **Bash**

    ```bash
    gh repo clone <facilitator-user>/devops-capstone ~/source/devops-capstone
    cd ~/source/devops-capstone
    code .
    ```

    **PowerShell**

    ```powershell
    gh repo clone <facilitator-user>/devops-capstone "$HOME/source/devops-capstone"
    Set-Location "$HOME/source/devops-capstone"
    code .
    ```

### Task 2: Review the shared files

1. Review the following files and note who owns them:

    - **infra/core.tf**: the AKS cluster **aks-\<prefix\>-cap** with one node, the Free tier, a system-assigned identity, and Azure CNI overlay. It also defines **local.core_name**, **local.location**, and **local.tags**.
    - **infra/providers.tf**: the kubernetes provider reads the connection from the cluster, so every Kubernetes object waits for the cluster automatically.
    - **.github/CODEOWNERS**: each component file is owned by one peer and the facilitator.
    - **.github/workflows/terraform.yml**: on a pull request, fmt, validate, offline tests, and a plan comment; on main, the same plan and an apply after the approval on the **capstone** environment.
    - **.github/pull_request_template.md**: the checklist of the six rules.
    - **templates/component-example.tf**: the starting point of every component.

2. Note the permissions of the peers: with the **Write** role, peers push branches and open pull requests, the ruleset blocks direct pushes to **main**, and only the facilitator changes the repository settings.

### Task 3: Read the platform report

1. Select the **Actions** tab and open the latest run of **verify**. If no run exists, select **verify** > **Run workflow**.

2. On the run summary page, review the **Platform report**: the command **kubectl get nodes** shows one node with the status **Ready**, and no namespace is managed by Terraform until the first component is merged.

    > [!NOTE]
    > The verify workflow signs in with the service principal and runs only read commands. Changes to the cluster always go through Terraform and the pipeline.

## Exercise 2: Build the component

The exercise consists of the following tasks:

- Task 1: Create the branch and the file
- Task 2: Implement the component
- Task 3: Document the component
- Task 4: Run the checks locally

### Task 1: Create the branch and the file

1. Create a branch from the latest main and copy the template. Replace **\<name\>** with the component name (**web**, **storage**, **monitoring**, or **quota**):

    **Bash**

    ```bash
    git switch main
    git pull
    git switch -c feature/<name>
    cp templates/component-example.tf infra/component-<name>.tf
    ```

    **PowerShell**

    ```powershell
    git switch main
    git pull
    git switch -c feature/<name>
    Copy-Item templates/component-example.tf infra/component-<name>.tf
    ```

2. Open **infra/component-\<name\>.tf** and replace every **example** with the component name. Use **Edit** > **Replace** (**Ctrl+H** on Windows, **Option+Command+F** on macOS) with **Match Case** selected.

3. Verify that no **example** remains. The command returns no output when the file is correct:

    **Bash**

    ```bash
    grep -n example infra/component-<name>.tf
    ```

    **PowerShell**

    ```powershell
    Select-String -CaseSensitive -Pattern example -Path infra/component-<name>.tf
    ```

### Task 2: Implement the component

1. Keep the pattern of the template: a variable **\<name\>_enabled** with the default **true**, a local **\<name\>_count**, **count = local.\<name\>_count** on every resource, and **[0]** when one resource references another.

2. Build the resources of the assigned component from the matching card below. Add every variable with a description, a type, and a default value.

3. Add an output named **\<name\>_...** that uses **try(..., null)**, so the output is **null** when the component is disabled.

    > [!NOTE]
    > The complete reference implementation of each card is in **solution/infra/component-\<name\>.tf**. Build the file from the card first, and compare it with the solution afterward.

#### Card: web

| Block | Name | Key settings |
|---|---|---|
| Variables | **web_enabled**, **web_replicas**, **web_image** | true; 1; **mcr.microsoft.com/azuredocs/aks-helloworld:v1** |
| kubernetes_namespace_v1 | **web** | labels **component = "web"**, **managed_by = "terraform"** |
| kubernetes_deployment_v1 | **web** in namespace web | labels **{ app = "web", component = "web" }**; container port 80; env **TITLE** = **"DevOps course capstone: ${var.team_name}"**; requests 50m/64Mi, limits 250m/128Mi |
| kubernetes_service_v1 | **web** in namespace web | type **LoadBalancer**; port 80 to target port 80; selector = the deployment labels |
| Output | **web_url** | `try("http://${kubernetes_service_v1.web[0].status[0].load_balancer[0].ingress[0].ip}", null)` |

#### Card: storage

| Block | Name | Key settings |
|---|---|---|
| Variables | **storage_enabled**, **storage_container_name** | true; **appdata** |
| azurerm_storage_account | **st${var.prefix}data${random_string.suffix.result}** | Standard, LRS, TLS1_2, **allow_nested_items_to_be_public = false**, tags **merge(local.tags, { component = "storage" })** |
| azurerm_storage_container | **var.storage_container_name** | **storage_account_id** of the account; access type private |
| kubernetes_namespace_v1 | **storage** | labels with **component** and **managed_by** |
| kubernetes_config_map_v1 | **storage-settings** | data: **account_name**, **blob_endpoint**, **container** (no keys, no connection strings) |
| Output | **storage_account_name** | `try(azurerm_storage_account.storage[0].name, null)` |

#### Card: monitoring

| Block | Name | Key settings |
|---|---|---|
| Variables | **monitoring_enabled**, **monitoring_retention_days** | true; 30 |
| azurerm_log_analytics_workspace | **log-${local.core_name}** | sku PerGB2018; retention from the variable; **daily_quota_gb = 0.5** (cost guard) |
| azurerm_monitor_diagnostic_setting | **diag-aks-to-log** | target **azurerm_kubernetes_cluster.main.id**; **enabled_log** category **kube-audit-admin**; **enabled_metric** category **AllMetrics** |
| Output | **monitoring_workspace_name** | `try(azurerm_log_analytics_workspace.monitoring[0].name, null)` |

#### Card: quota

| Block | Name | Key settings |
|---|---|---|
| Variables | **quota_enabled**, **quota_max_pods** | true; **"10"** (a string, as Kubernetes quantities are strings) |
| kubernetes_namespace_v1 | **sandbox** | labels with **component = "quota"** and **managed_by** |
| kubernetes_resource_quota_v1 | **sandbox-quota** | hard: pods, **requests.cpu = 500m**, **requests.memory = 512Mi**, **limits.cpu = 1**, **limits.memory = 1Gi** |
| kubernetes_limit_range_v1 | **sandbox-defaults** | type Container; default 100m/128Mi; default_request 50m/64Mi |
| kubernetes_config_map_v1 | **team-info** | data: **team = var.team_name**, **purpose** |
| Output | **quota_namespace** | `try(kubernetes_namespace_v1.quota[0].metadata[0].name, null)` |

### Task 3: Document the component

1. Create **docs/components/\<name\>.md** with the five sections listed in **docs/components/README.md**: purpose, resources and objects, variables and defaults, verification, and estimated cost.

2. Compare the result with **solution/docs/components/\<name\>.md**.

### Task 4: Run the checks locally

1. Run the same checks as the pipeline, without a backend and without Azure credentials. These commands are the same in both shells:

    ```bash
    terraform -chdir=infra fmt -recursive
    terraform -chdir=infra init -backend=false -input=false
    terraform -chdir=infra validate
    terraform -chdir=infra test
    ```

2. Fix every error before pushing. The test **core_names** applies the whole configuration, including the new component, against mocked providers.

3. Verify that only your two files changed:

    ```bash
    git status --short
    ```

    > [!IMPORTANT]
    > If **git status** shows a change to a shared file, undo it with **git restore \<file\>**. A change to a shared file is the only way to create a merge conflict in this repository.

## Exercise 3: Open and review pull requests

The exercise consists of the following tasks:

- Task 1: Open the pull request
- Task 2: Review the plan of your component
- Task 3: Review the pull request of a peer

### Task 1: Open the pull request

1. Commit and push the branch, and create the pull request. GitHub fills the description with the checklist of the template. These commands are the same in both shells:

    ```bash
    git add infra/component-<name>.tf docs/components/<name>.md
    git commit -m "Add <name> component"
    git push -u origin feature/<name>
    gh pr create --title "Add <name> component" --body-file .github/pull_request_template.md
    ```

2. Open the pull request in the browser (**gh pr view --web**), fill in the name and the owner, and select each checklist item after checking it.

3. Note that GitHub requested reviews from the code owners of the files automatically.

### Task 2: Review the plan of your component

1. Wait for the check **capstone / Plan** and open the plan comment.

2. Verify that every resource in the plan belongs to your component, and that the summary shows **0 to change, 0 to destroy**:

    - web: 3 to add (namespace, deployment, service).
    - storage: 4 to add (account, container, namespace, ConfigMap).
    - monitoring: 2 to add (workspace, diagnostic setting).
    - quota: 4 to add (namespace, quota, limit range, ConfigMap).

    > [!NOTE]
    > A resource of another component in the plan means that a rule is broken. Fix the file before asking for a review. A change to the core that appears in every plan is a matter for the facilitator.

### Task 3: Review the pull request of a peer

1. Open the pull request of the next peer in the list (web reviews storage, storage reviews monitoring, monitoring reviews quota, quota reviews web).

2. Select **Files changed** and check the six rules: only two new files, every name starts with the component name, every variable has a default, only core values are used.

3. Read the plan comment and compare it with the expected counts above.

4. Select **Review changes**, write a short comment, and select **Approve** or **Request changes**.

    > [!NOTE]
    > The ruleset requires one approval from a code owner. The facilitator is a code owner of every component, so a peer review is the second pair of eyes, not a blocker.

## Exercise 4: Merge in any order and apply

The exercise consists of the following tasks:

- Task 1: Merge the pull request
- Task 2: Follow the apply and verify the component

### Task 1: Merge the pull request

1. When the check passes and the required approval exists, select **Squash and merge** and **Confirm squash and merge**. Delete the branch.

2. Do not wait for the other peers: the order of the merges does not matter.

    > [!NOTE]
    > If the branch is behind main, GitHub may show **Update branch**. Updating is safe, because no other pull request touched your files.

### Task 2: Follow the apply and verify the component

1. Select the **Actions** tab and open the run of **capstone** started by the merge. When several peers merge at the same time, the runs queue because of the concurrency group **capstone-state**.

2. Wait for the facilitator to approve the **capstone** environment and for the job **Apply** to finish. Review the step **Show outputs**: the output of your component has a value, and the outputs of components not merged yet are **null**.

3. Open the run of **verify** that starts after the apply and review the platform report:

    - web: the namespace **web**, the pod in the state **Running**, and the service with an **EXTERNAL-IP**. Open **http://\<EXTERNAL-IP\>** and verify that the page shows the team name.
    - storage: the namespace **storage** and the ConfigMap **storage-settings**; the storage account in the Azure resource list.
    - monitoring: the workspace **log-\<prefix\>-cap** in the Azure resource list. The facilitator can show the audit rows with the query `AKSAuditAdmin | take 10` after a few minutes.
    - quota: the namespace **sandbox** with the ResourceQuota **sandbox-quota** (used and hard values) and the LimitRange **sandbox-defaults**.

4. Add a comment with the evidence to the merged pull request, for example the relevant lines of the report.

## Exercise 5: Prove that the component is independent

The exercise consists of the following tasks:

- Task 1: Disable the component in a plan-only pull request

### Task 1: Disable the component in a plan-only pull request

1. Create a branch from the latest main:

    ```bash
    git switch main
    git pull
    git switch -c test/disable-<name>
    ```

2. In your file, set the default of **\<name\>_enabled** to **false**, and save the file.

3. Commit, push, and open a draft pull request:

    ```bash
    git commit -am "Test: disable <name>"
    git push -u origin test/disable-<name>
    gh pr create --draft --fill
    ```

4. Read the plan comment and verify that it destroys only the resources of your component, and that the core and the other components show no change.

5. Close the pull request without merging and delete the branches:

    ```bash
    gh pr close test/disable-<name> --delete-branch
    git switch main
    git branch -D test/disable-<name>
    ```

    > [!NOTE]
    > The facilitator tested the four solution components before the course: all 16 combinations of enabled and disabled components are valid, and all 24 merge orders of the four branches complete without a Git conflict.

## Exercise 6: Clean up

The exercise consists of the following tasks:

- Task 1: Confirm the destroy

### Task 1: Confirm the destroy

1. When every component is verified, the facilitator runs the workflow **terraform-destroy** and approves it.

2. Open the run and note the order of the destroy: the Kubernetes objects first, then the Azure components, then the cluster.

3. Run **verify** manually and note the message that the cluster does not exist.

4. Delete the local clone if it is no longer needed. Close Visual Studio Code first, so that the folder is not in use:

    **Bash**

    ```bash
    cd ~
    rm -rf ~/source/devops-capstone
    ```

    **PowerShell**

    ```powershell
    Set-Location $HOME
    Remove-Item -Recurse -Force "$HOME/source/devops-capstone"
    ```

## Review

The following table maps the practices of the capstone to the modules of the course.

| Practice in the capstone | Module |
|---|---|
| Branches, pull requests, reviews, and CODEOWNERS | Module 2: Git and the GitHub flow |
| Resource group, identity, and least privilege | Module 3: Azure fundamentals for DevOps |
| Remote state, count, naming, and outputs | Modules 4 and 5: Terraform |
| Workflow with plan comment, artifacts, and environments | Modules 6 and 7: YAML and GitHub Actions |
| Required checks, offline tests, and secrets as GitHub secrets | Module 9: DevSecOps for IaC |
| AKS, the kubernetes provider, and conflict-free components | Module 10: Capstone |
