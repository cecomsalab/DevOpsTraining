# Lab 10 - Capstone: Team AKS Platform

## Estimated timing: 90 minutes

## Prerequisites

- No previous lab is required. Labs 07 and 09 are recommended, because they introduce plan comments, required checks, and environment approvals.
- A GitHub acc# Lab 10 - Capstone: Team AKS Platform

## Estimated timing: 90 minutes

## Prerequisites

- No previous lab is required. Labs 07 and 09 are recommended, because they introduce plan comments, required checks, and environment approvals.
- A GitHub account, an invitation to the team repository from the facilitator, and the full name of that repository (for example **cecomsalab/aksdemo**). The facilitator prepares the repository with the **Lab 10 - Facilitator Guide**.
- Git, Terraform 1.9 or later, the GitHub CLI, and Visual Studio Code. Exercise 1, Task 1 lists the installation commands.
- No Azure credentials are needed: the pipeline uses the service principal of the facilitator.

## Objectives

This lab covers the following objectives:

- Work in one shared repository with one Terraform state and one pipeline
- Build an optional component in an own file that never conflicts with the components of other peers
- Review the pull request of a peer with the plan comment and the checklist
- Merge in any order and follow the apply through the environment approval
- Verify the platform with the read-only kubectl report
- Prove that a component can be removed without affecting the others

A team of three or four peers and a facilitator builds one small Azure Kubernetes Service (AKS) platform. The facilitator owns the core: the AKS cluster, the providers, the pipeline, and the secrets. Each peer owns one component in one new file. The components follow six rules, so the pull requests can be merged and applied in any order, and the result is always the same.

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

- **One new file per component**: `infra/component-<name>.tf` and `docs/components/<name>.md`. Shared files are never edited.
- **Every name starts with the component name**: variables, locals, resources, and outputs, for example `web_enabled` and `kubernetes_service_v1.web`.
- **Every variable has a default value**, so no shared values file changes.
- **Only core values are used**: `local.location`, `local.tags`, `local.core_name`, `data.azurerm_resource_group.team`, `azurerm_kubernetes_cluster.main`, and `random_string.suffix`.
- **No reference to another component**, so any subset of components is valid.
- **Kubernetes objects live in the own namespace** of the component.

## Where the steps happen

- Each step starts with the place where it happens: **Terminal** (Git Bash on Windows, Terminal on macOS, or a Linux shell), **GitHub (browser)** (the team repository on github.com, signed in with the own account), or **Visual Studio Code** (the editor, opened on the repository folder).
- The terminal commands work in Bash, Git Bash, and zsh. Each task starts with the commands that it needs, so it also works in a new terminal.

## Exercise 1: Join the team repository

The exercise consists of the following tasks:

- Task 1: Install and sign in to the tools
- Task 2: Accept the invitation and clone the repository
- Task 3: Review the shared files
- Task 4: Read the platform report

### Task 1: Install and sign in to the tools

1. **Terminal:** Install the tools that are missing with the commands for the operating system:

   ```bash
   # Windows (PowerShell)
   winget install --exact --id Git.Git
   winget install --exact --id HashiCorp.Terraform
   winget install --exact --id GitHub.cli
   winget install --exact --id Microsoft.VisualStudioCode

   # macOS (Homebrew)
   brew install git gh
   brew tap hashicorp/tap && brew install hashicorp/tap/terraform
   brew install --cask visual-studio-code
   ```

   > **Note:** On Linux, install Terraform from https://developer.hashicorp.com/terraform/install and the GitHub CLI from https://github.com/cli/cli#installation. No Azure CLI is needed for this lab.

2. **Terminal:** Close and open the terminal again. On Windows, open **Git Bash** from the Start menu and use it for every command in this lab. Verify the versions:

   ```bash
   git --version
   terraform version
   gh --version
   ```

3. **Terminal:** Sign in to GitHub (select **GitHub.com**, **HTTPS**, **Yes** to authenticate Git, and **Login with a web browser**), and set the name and e-mail address of the commits:

   ```bash
   gh auth login
   git config --global user.name "First Last"
   git config --global user.email "<e-mail-of-the-github-account>"
   ```

### Task 2: Accept the invitation and clone the repository

1. **GitHub (browser):** Open the invitation e-mail or **https://github.com/notifications** and select **Accept invitation** for the team repository.

2. **Terminal:** Store two settings in the file **\~/.devops-capstone-peer.env**: **TEAM_REPO**, the full name of the team repository in the form owner/name, and **REPO_DIR**, the local folder for the clone. Replace the example values when the facilitator gives another repository name or when the clone should live in another folder:

   ```bash
   printf '%s\n' \
     'export TEAM_REPO="cecomsalab/aksdemo"' \
     'export REPO_DIR="$HOME/source/aksdemo"' >> ~/.devops-capstone-peer.env
   source ~/.devops-capstone-peer.env && echo "$TEAM_REPO into $REPO_DIR"
   ```

3. **Terminal:** Clone the repository into that folder and open it in Visual Studio Code:

   ```bash
   gh repo clone "$TEAM_REPO" "$REPO_DIR"
   cd "$REPO_DIR"
   code .
   ```

   > **Note:** When a setting appears twice in the file, the last line wins. `code ~/.devops-capstone-peer.env` opens the file for changes.

### Task 3: Review the shared files

1. **Visual Studio Code:** Review the following files and note who owns them:

   - **infra/core.tf**: the AKS cluster `aks-<prefix>-cap` with one node, the Free tier, a system-assigned identity, and Azure CNI overlay. It also defines `local.core_name`, `local.location`, and `local.tags`.
   - **infra/providers.tf**: the kubernetes provider reads the connection from the cluster, so every Kubernetes object waits for the cluster automatically.
   - **.github/CODEOWNERS**: each component file is owned by one peer and the facilitator.
   - **.github/workflows/terraform.yml**: on a pull request, fmt, validate, offline tests, and a plan comment; on main, the same plan and an apply after the approval on the **capstone** environment.
   - **.github/pull_request_template.md**: the checklist of the six rules.
   - **templates/component-example.tf**: the starting point of every component.

2. **Terminal:** Verify the own access to the repository and the rules that protect **main**. Run the commands in the repository folder; `gh api` fills in `{owner}` and `{repo}` from the clone:

   ```bash
   source ~/.devops-capstone-peer.env
   cd "$REPO_DIR"
   gh api 'repos/{owner}/{repo}' --jq .permissions
   gh api 'repos/{owner}/{repo}/rules/branches/main' --jq '.[].type'
   ```

3. **Terminal:** Compare the output with the expected values:

   - **permissions**: `"push": true` and `"admin": false`. Peers push branches and open pull requests; only the facilitator changes the repository settings, so the **Settings** tab does not appear on the repository page.
   - **rules on main**: `deletion`, `non_fast_forward`, `pull_request`, and `required_status_checks`. Direct pushes to **main** are rejected; every change goes through a pull request that needs an approval and the check **Plan**.

   > **Note:** If the rules list is empty, the facilitator has not created the ruleset yet (Exercise 4 of the facilitator guide).

### Task 4: Read the platform report

1. **GitHub (browser):** Select the **Actions** tab and open the latest run of **verify**. If no run exists, select **verify** &gt; **Run workflow**.

2. **GitHub (browser):** On the run summary page, review the **Platform report**: the command `kubectl get nodes` shows one node with the status **Ready**, and no namespace is managed by Terraform until the first component is merged.

   > **Note:** The verify workflow signs in with the service principal and runs only read commands. Changes to the cluster always go through Terraform and the pipeline.

## Exercise 2: Build the component

The exercise consists of the following tasks:

- Task 1: Create the branch and the file
- Task 2: Learn the parts of a Terraform file
- Task 3: Build the component
- Task 4: Document the component
- Task 5: Run the checks locally

> **Note:** Every command of Exercises 2 to 5 runs from the root of the local repository, the folder in the setting **REPO_DIR** that contains **infra** and **.github**. Each task starts with `source ~/.devops-capstone-peer.env` and `cd "$REPO_DIR"`, so each task also works in a new terminal. The sign-in of the GitHub CLI stays valid in every terminal. The commands work in Bash, Git Bash, and zsh.

### Task 1: Create the branch and the file

1. **Terminal:** Create a branch from the latest main. Replace `<name>` with the component name (**web**, **storage**, **monitoring**, or **quota**):

   ```bash
   source ~/.devops-capstone-peer.env
   cd "$REPO_DIR"
   git switch main && git pull
   git switch -c feature/<name>
   cp templates/component-example.tf infra/component-<name>.tf
   ```

2. **Visual Studio Code:** Open **infra/component-&lt;name&gt;.tf** and replace every `example` with the component name. Use **Edit** &gt; **Replace** (**Ctrl+H**) with **Match Case** selected.

3. **Terminal:** Verify that no `example` remains. The command prints nothing when the replacement is complete; every line it prints still needs the component name:

   ```bash
   grep -n example infra/component-<name>.tf
   ```

4. **Visual Studio Code:** Verify the names of the five blocks of the file. With the monitoring component, for example, they are `variable "monitoring_enabled"`, `locals`, `resource "kubernetes_namespace_v1" "monitoring"`, `resource "kubernetes_config_map_v1" "monitoring"`, and `output "monitoring_namespace"`.

### Task 2: Learn the parts of a Terraform file

A Terraform file is a list of blocks, and every block describes one thing: an input, a calculated value, an object in Azure or Kubernetes, or an output. The file copied from the template already has five blocks. This task explains them with the web component as the example; the other components have the same blocks with their own name.

The components use only a few pieces of syntax:

| Piece | Example | Rule |
|---|---|---|
| Argument | `name = "web"` | A name, an equal sign, and a value |
| Nested block | `metadata { ... }` | A name and braces; no equal sign |
| Text (string) | `"web"` | Always in double quotes |
| Number, true or false | `1`, `true` | No quotes |
| Map | `{ cpu = "50m", memory = "64Mi" }` | Pairs of key and value; commas only inside a map |
| Value inside text | `"log-${local.core_name}"` | `${...}` inserts a value into a string |
| Comment | `# text` | Ignored by Terraform |

1. **Visual Studio Code:** Open **infra/component-&lt;name&gt;.tf** and find the five blocks of the template, from top to bottom:

   - `variable "<name>_enabled"`: an input with a default value. It switches the whole component on or off.
   - `locals`: values calculated inside the file. `<name>_count` is **1** when the component is on and **0** when it is off.
   - `resource "kubernetes_namespace_v1" "<name>"`: a namespace in the cluster, the home of the Kubernetes objects of the component.
   - `resource "kubernetes_config_map_v1" "<name>"`: a ConfigMap, a small set of settings in that namespace.
   - `output "<name>_namespace"`: a value that Terraform prints after the apply.
   - The lines that start with `#` are comments with the six rules. Terraform ignores them.

2. **Visual Studio Code:** Read the parts of one block. The namespace block of the template, with each part explained in a comment above it:

   ```hcl
   # Block type: resource. Resource type: kubernetes_namespace_v1. Local name: web.
   resource "kubernetes_namespace_v1" "web" {
     # Argument: a name, an equal sign, and a value.
     count = local.web_count

     # Nested block: a name and braces, no equal sign.
     metadata {
       name   = "web"
       labels = { component = "web", managed_by = "terraform" }
     }
   }
   ```

3. **Visual Studio Code:** Learn the four ideas that every component uses:

   - **Resource type and local name**: `kubernetes_namespace_v1` is the kind of object, defined by the provider; `web` is the name of the block inside Terraform. The local name is always the component name (rule 2). The name in Kubernetes or Azure is a separate argument, for example `name = "web"`.
   - **count**: `count = local.web_count` creates the object once when `web_enabled` is true and zero times when it is false. Every resource of a component starts with this line, so the switch turns off the whole component.
   - **References with [0]**: because of `count`, Terraform keeps each object in a list, so another block reads it with `[0]`, for example `kubernetes_namespace_v1.web[0].metadata[0].name`. `metadata` is a nested block, and nested blocks are lists too, hence the second `[0]`.
   - **var, local, and core values**: `var.web_enabled` reads a variable, and `local.web_count` reads a local. The values of the core in **core.tf** and **variables.tf**, such as `local.location`, `local.tags`, `var.prefix`, and `var.team_name`, are available in every component file (rule 4).

4. **Terminal:** Prepare Terraform once and check the starting file. `init` downloads the providers without connecting to Azure, and `validate` checks the syntax and the references:

   ```bash
   source ~/.devops-capstone-peer.env
   cd "$REPO_DIR"
   terraform -chdir=infra init -backend=false -input=false
   terraform -chdir=infra validate
   ```

5. **Terminal:** Verify the message **Success! The configuration is valid.**

### Task 3: Build the component

The following sections build each component block by block. Follow only the section of the assigned component. Every step names where the new block goes and shows its complete code.

1. **Terminal:** Keep this check at hand and run it after every step, once the file is saved (**Ctrl+S**, or **Cmd+S** on macOS). `fmt` fixes the spacing, and `validate` reports typing errors with the line number of the file:

   ```bash
   source ~/.devops-capstone-peer.env
   cd "$REPO_DIR"
   terraform -chdir=infra fmt
   terraform -chdir=infra validate
   ```

2. **Visual Studio Code:** Go to the section of the assigned component below: web, storage, monitoring, or quota.

   > **Note:** The finished file of each component is in **solution/infra/component-&lt;name&gt;.tf**. Use it to compare when an error is hard to find, not as a shortcut: every block is explained in the steps.

### Component web (peer 1)

> **Note:** This section is only for the **web** component. Every block in it has **web** in its name; a block with the name of another component belongs to another section.

The web component runs a small public web page: a namespace, a deployment that keeps the pod running, and a service of type LoadBalancer that gives the page a public IP address.

1. **Visual Studio Code:** Delete two blocks of the template that the web component does not use: the resource block `resource "kubernetes_config_map_v1" "web"` and the output block `output "web_namespace"` at the end of the file. A block runs from its first line to its closing brace `}`. Keep `variable "web_enabled"`, `locals`, and `resource "kubernetes_namespace_v1" "web"`. After this step, the file has 3 blocks: `variable "web_enabled"`, `locals`, `resource "kubernetes_namespace_v1" "web"`.

2. **Visual Studio Code:** Below the block `variable "web_enabled"`, add the two inputs of the component: the number of pods and the container image. Every variable has a description, a type, and a default value (rule 3):

   ```hcl
   variable "web_replicas" {
     description = "Number of web pods."
     type        = number
     default     = 1
   }

   variable "web_image" {
     description = "Container image of the web page."
     type        = string
     default     = "mcr.microsoft.com/azuredocs/aks-helloworld:v1"
   }
   ```

3. **Visual Studio Code:** Replace the block `locals` with the following one. The new local `web_labels` holds the labels that the service uses to find the pods of the deployment:

   ```hcl
   locals {
     web_count  = var.web_enabled ? 1 : 0
     web_labels = { app = "web", component = "web" }
   }
   ```

4. **Visual Studio Code:** Leave the namespace block of the template as it is. It already creates the namespace **web**, where every Kubernetes object of the component lives (rule 6).

   ```hcl
   resource "kubernetes_namespace_v1" "web" {
     count = local.web_count

     metadata {
       name   = "web"
       labels = { component = "web", managed_by = "terraform" }
     }
   }
   ```

5. **Visual Studio Code:** Below the namespace block, add the deployment. Read it from the outside in: `metadata` names the deployment and places it in the namespace, `spec` &gt; `template` describes each pod, and `container` describes the web server inside the pod. `${var.team_name}` inserts the team name into the page title:

   ```hcl
   resource "kubernetes_deployment_v1" "web" {
     count = local.web_count

     metadata {
       name      = "web"
       namespace = kubernetes_namespace_v1.web[0].metadata[0].name
       labels    = local.web_labels
     }

     spec {
       replicas = var.web_replicas

       selector {
         match_labels = local.web_labels
       }

       template {
         metadata {
           labels = local.web_labels
         }

         spec {
           container {
             name  = "web"
             image = var.web_image

             port {
               container_port = 80
             }

             env {
               name  = "TITLE"
               value = "DevOps course capstone: ${var.team_name}"
             }

             resources {
               requests = { cpu = "50m", memory = "64Mi" }
               limits   = { cpu = "250m", memory = "128Mi" }
             }
           }
         }
       }
     }
   }
   ```

6. **Visual Studio Code:** Below the deployment, add the service. `type = "LoadBalancer"` gives the page a public IP address, and `selector` sends the traffic to the pods that carry the web labels:

   ```hcl
   resource "kubernetes_service_v1" "web" {
     count = local.web_count

     metadata {
       name      = "web"
       namespace = kubernetes_namespace_v1.web[0].metadata[0].name
     }

     spec {
       selector = local.web_labels
       type     = "LoadBalancer"

       port {
         port        = 80
         target_port = 80
       }
     }
   }
   ```

7. **Visual Studio Code:** At the end of the file, add the output. It builds the address of the page from the public IP address of the service. `try(..., null)` returns null instead of an error while the IP address is not assigned yet or when the component is disabled:

   ```hcl
   output "web_url" {
     description = "Public URL of the web page (null when the component is disabled)."
     value       = try("http://${kubernetes_service_v1.web[0].status[0].load_balancer[0].ingress[0].ip}", null)
   }
   ```

8. **Terminal:** Run the check and verify **Success! The configuration is valid.** Then continue with Task 4:

   ```bash
   source ~/.devops-capstone-peer.env
   cd "$REPO_DIR"
   terraform -chdir=infra fmt
   terraform -chdir=infra validate
   ```

### Component storage (peer 2)

> **Note:** This section is only for the **storage** component. Every block in it has **storage** in its name; a block with the name of another component belongs to another section.

The storage component creates an Azure storage account with a blob container, and publishes the names of both in a ConfigMap inside its own namespace.

1. **Visual Studio Code:** Delete two blocks of the template: the resource block `resource "kubernetes_config_map_v1" "storage"` and the output block `output "storage_namespace"` at the end of the file. A block runs from its first line to its closing brace `}`. The steps below add a new ConfigMap and a new output. Keep `variable "storage_enabled"`, `locals`, and `resource "kubernetes_namespace_v1" "storage"`. After this step, the file has 3 blocks: `variable "storage_enabled"`, `locals`, `resource "kubernetes_namespace_v1" "storage"`.

2. **Visual Studio Code:** Below the block `variable "storage_enabled"`, add the input for the name of the blob container. It has a description, a type, and a default value (rule 3):

   ```hcl
   variable "storage_container_name" {
     description = "Name of the blob container."
     type        = string
     default     = "appdata"
   }
   ```

3. **Visual Studio Code:** Leave the namespace block of the template as it is. It already creates the namespace **storage** for the ConfigMap of the component (rule 6).

   ```hcl
   resource "kubernetes_namespace_v1" "storage" {
     count = local.storage_count

     metadata {
       name   = "storage"
       labels = { component = "storage", managed_by = "terraform" }
     }
   }
   ```

4. **Visual Studio Code:** Below the namespace block, add the storage account. A storage account name must be unique in Azure and have 3 to 24 lowercase letters and numbers, so the name joins `st`, the prefix of the team, the word `data`, and the random suffix of the core with `${...}`. The resource group, the location, and the tags come from the core (rule 4):

   ```hcl
   resource "azurerm_storage_account" "storage" {
     count = local.storage_count

     name                            = "st${var.prefix}data${random_string.suffix.result}"
     resource_group_name             = data.azurerm_resource_group.team.name
     location                        = local.location
     account_tier                    = "Standard"
     account_replication_type        = "LRS"
     min_tls_version                 = "TLS1_2"
     allow_nested_items_to_be_public = false
     tags                            = merge(local.tags, { component = "storage" })
   }
   ```

5. **Visual Studio Code:** Below the storage account, add the blob container. `azurerm_storage_account.storage[0].id` reads the ID of the account above; `[0]` is needed because `count` turns every resource into a list:

   ```hcl
   resource "azurerm_storage_container" "storage" {
     count = local.storage_count

     name                  = var.storage_container_name
     storage_account_id    = azurerm_storage_account.storage[0].id
     container_access_type = "private"
   }
   ```

6. **Visual Studio Code:** Below the container, add the ConfigMap. A ConfigMap hands settings to the applications of a namespace. This one holds only names and addresses, never keys or connection strings:

   ```hcl
   # Non secret settings only. Keys and connection strings never go into a ConfigMap.
   resource "kubernetes_config_map_v1" "storage" {
     count = local.storage_count

     metadata {
       name      = "storage-settings"
       namespace = kubernetes_namespace_v1.storage[0].metadata[0].name
     }

     data = {
       account_name  = azurerm_storage_account.storage[0].name
       blob_endpoint = azurerm_storage_account.storage[0].primary_blob_endpoint
       container     = var.storage_container_name
     }
   }
   ```

7. **Visual Studio Code:** At the end of the file, add the output. `try(..., null)` returns null instead of an error when the component is disabled:

   ```hcl
   output "storage_account_name" {
     description = "Name of the storage account (null when the component is disabled)."
     value       = try(azurerm_storage_account.storage[0].name, null)
   }
   ```

8. **Terminal:** Run the check and verify **Success! The configuration is valid.** Then continue with Task 4:

   ```bash
   source ~/.devops-capstone-peer.env
   cd "$REPO_DIR"
   terraform -chdir=infra fmt
   terraform -chdir=infra validate
   ```

### Component monitoring (peer 3)

> **Note:** This section is only for the **monitoring** component. Every block in it has **monitoring** in its name; a block with the name of another component belongs to another section.

The monitoring component creates a Log Analytics workspace and sends the audit log and the metrics of the AKS cluster to it. It creates Azure resources only, no Kubernetes objects.

1. **Visual Studio Code:** Delete three blocks of the template: the two resource blocks `resource "kubernetes_namespace_v1" "monitoring"` and `resource "kubernetes_config_map_v1" "monitoring"`, and the output block `output "monitoring_namespace"` at the end of the file. A block runs from its first line to its closing brace `}`. The monitoring component creates no Kubernetes objects, so it needs none of the three. Keep `variable "monitoring_enabled"` and `locals`. After this step, the file has 2 blocks: `variable "monitoring_enabled"`, `locals`.

2. **Visual Studio Code:** Below the block `variable "monitoring_enabled"`, add the input for the number of days that the logs are kept. It has a description, a type, and a default value (rule 3):

   ```hcl
   variable "monitoring_retention_days" {
     description = "Days that the logs are kept."
     type        = number
     default     = 30
   }
   ```

3. **Visual Studio Code:** Below the block `locals`, add the Log Analytics workspace, the place where the logs are stored. The name uses `${local.core_name}` from the core, for example **log-aksdemo-cap**. `daily_quota_gb = 0.5` stops the intake after 0.5 GB per day, a cost guard for the lab:

   ```hcl
   resource "azurerm_log_analytics_workspace" "monitoring" {
     count = local.monitoring_count

     name                = "log-${local.core_name}"
     location            = local.location
     resource_group_name = data.azurerm_resource_group.team.name
     sku                 = "PerGB2018"
     retention_in_days   = var.monitoring_retention_days
     daily_quota_gb      = 0.5 # cost guard for the lab
     tags                = merge(local.tags, { component = "monitoring" })
   }
   ```

4. **Visual Studio Code:** Below the workspace, add the diagnostic setting, which connects the cluster to the workspace. `target_resource_id` reads the ID of the cluster from **core.tf** (rule 4). `enabled_log` and `enabled_metric` are nested blocks that choose what is sent:

   ```hcl
   # A separate resource: the cluster definition in core.tf does not change.
   resource "azurerm_monitor_diagnostic_setting" "monitoring" {
     count = local.monitoring_count

     name                       = "diag-aks-to-log"
     target_resource_id         = azurerm_kubernetes_cluster.main.id
     log_analytics_workspace_id = azurerm_log_analytics_workspace.monitoring[0].id

     enabled_log {
       category = "kube-audit-admin"
     }

     enabled_metric {
       category = "AllMetrics"
     }
   }
   ```

5. **Visual Studio Code:** At the end of the file, add the output. `try(..., null)` returns null instead of an error when the component is disabled:

   ```hcl
   output "monitoring_workspace_name" {
     description = "Name of the Log Analytics workspace (null when the component is disabled)."
     value       = try(azurerm_log_analytics_workspace.monitoring[0].name, null)
   }
   ```

6. **Terminal:** Run the check and verify **Success! The configuration is valid.** Then continue with Task 4:

   ```bash
   source ~/.devops-capstone-peer.env
   cd "$REPO_DIR"
   terraform -chdir=infra fmt
   terraform -chdir=infra validate
   ```

### Component quota (peer 4)

> **Note:** This section is only for the **quota** component. Every block in it has **quota** in its name; a block with the name of another component belongs to another section.

The quota component creates a sandbox namespace with limits: a ResourceQuota caps the total use of the namespace, a LimitRange gives defaults to containers, and a ConfigMap holds team information.

1. **Visual Studio Code:** Delete one block of the template: the resource block `resource "kubernetes_config_map_v1" "quota"`, from its first line to its closing brace `}`; step 6 adds a new ConfigMap. Keep `variable "quota_enabled"`, `locals`, the namespace block, and the output block `output "quota_namespace"` at the end of the file. After this step, the file has 4 blocks: `variable "quota_enabled"`, `locals`, `resource "kubernetes_namespace_v1" "quota"`, `output "quota_namespace"`.

2. **Visual Studio Code:** Below the block `variable "quota_enabled"`, add the input for the maximum number of pods. The type is **string**, because Kubernetes writes quantities as text, for example `"10"` or `"500m"`:

   ```hcl
   variable "quota_max_pods" {
     description = "Maximum number of pods in the sandbox namespace."
     type        = string
     default     = "10"
   }
   ```

3. **Visual Studio Code:** In the namespace block, change `name = "quota"` to `name = "sandbox"`. The local name of the block stays **quota** (rule 2); only the name in Kubernetes changes. The block then reads:

   ```hcl
   resource "kubernetes_namespace_v1" "quota" {
     count = local.quota_count

     metadata {
       name   = "sandbox"
       labels = { component = "quota", managed_by = "terraform" }
     }
   }
   ```

4. **Visual Studio Code:** Below the namespace block, add the ResourceQuota, which caps the total use of the namespace. Keys with a dot, such as `"requests.cpu"`, need quotes:

   ```hcl
   resource "kubernetes_resource_quota_v1" "quota" {
     count = local.quota_count

     metadata {
       name      = "sandbox-quota"
       namespace = kubernetes_namespace_v1.quota[0].metadata[0].name
     }

     spec {
       hard = {
         pods              = var.quota_max_pods
         "requests.cpu"    = "500m"
         "requests.memory" = "512Mi"
         "limits.cpu"      = "1"
         "limits.memory"   = "1Gi"
       }
     }
   }
   ```

5. **Visual Studio Code:** Below the ResourceQuota, add the LimitRange. It gives default requests and limits to containers that set none, so such pods still fit into the quota:

   ```hcl
   # Pods without requests and limits receive these defaults.
   resource "kubernetes_limit_range_v1" "quota" {
     count = local.quota_count

     metadata {
       name      = "sandbox-defaults"
       namespace = kubernetes_namespace_v1.quota[0].metadata[0].name
     }

     spec {
       limit {
         type            = "Container"
         default         = { cpu = "100m", memory = "128Mi" }
         default_request = { cpu = "50m", memory = "64Mi" }
       }
     }
   }
   ```

6. **Visual Studio Code:** Above the output at the end of the file, add the ConfigMap with the team information. `var.team_name` comes from the shared variables of the core:

   ```hcl
   resource "kubernetes_config_map_v1" "quota" {
     count = local.quota_count

     metadata {
       name      = "team-info"
       namespace = kubernetes_namespace_v1.quota[0].metadata[0].name
     }

     data = {
       team    = var.team_name
       purpose = "Sandbox for experiments inside fixed limits"
     }
   }
   ```

7. **Visual Studio Code:** Leave the output of the template as it is. It already returns the name of the namespace, or null when the component is disabled.

   ```hcl
   output "quota_namespace" {
     description = "Namespace of the quota component (null when disabled)."
     value       = try(kubernetes_namespace_v1.quota[0].metadata[0].name, null)
   }
   ```

8. **Terminal:** Run the check and verify **Success! The configuration is valid.** Then continue with Task 4:

   ```bash
   source ~/.devops-capstone-peer.env
   cd "$REPO_DIR"
   terraform -chdir=infra fmt
   terraform -chdir=infra validate
   ```

### Task 4: Document the component

1. **Visual Studio Code:** Create **docs/components/&lt;name&gt;.md** with the five sections listed in **docs/components/README.md**: purpose, resources and objects, variables and defaults, verification, and estimated cost.

2. **Visual Studio Code:** Compare the result with **solution/docs/components/&lt;name&gt;.md**.

### Task 5: Run the checks locally

1. **Terminal:** Run the same checks as the pipeline from the root of the local repository, the folder that contains **infra**. The option `-chdir=infra` runs each command in the **infra** subfolder; no backend and no Azure credentials are needed:

   ```bash
   source ~/.devops-capstone-peer.env
   cd "$REPO_DIR"
   terraform -chdir=infra fmt -recursive
   terraform -chdir=infra init -backend=false -input=false
   terraform -chdir=infra validate
   terraform -chdir=infra test
   ```

2. **Visual Studio Code:** Fix every error before pushing. The test **core_names** applies the whole configuration, including the new component, against mocked providers.

3. **Terminal:** Verify that only the two own files changed:

   ```bash
   git status --short
   ```

   > **Important:** If `git status` shows a change to a shared file, undo it with `git restore <file>`. A change to a shared file is the only way to create a merge conflict in this repository.

## Exercise 3: Open and review pull requests

The exercise consists of the following tasks:

- Task 1: Open the pull request
- Task 2: Review the plan of the own component
- Task 3: Review the pull request of a peer

### Task 1: Open the pull request

1. **Terminal:** Commit and push the branch, and create the pull request. GitHub fills the description with the checklist of the template:

   ```bash
   source ~/.devops-capstone-peer.env
   cd "$REPO_DIR"
   git add infra/component-<name>.tf docs/components/<name>.md
   git commit -m "Add <name> component"
   git push -u origin feature/<name>
   gh pr create --title "Add <name> component" \
     --body-file .github/pull_request_template.md
   ```

2. **GitHub (browser):** Open the pull request in the browser (`gh pr view --web`), fill in the name and the owner, and select each checklist item after checking it.

3. **GitHub (browser):** Note that GitHub requested reviews from the code owners of the files automatically.

### Task 2: Review the plan of the own component

1. **GitHub (browser):** Wait for the check **capstone / Plan** and open the plan comment.

2. **GitHub (browser):** Verify that every resource in the plan belongs to the own component, and that the summary shows **0 to change, 0 to destroy**:

   - web: 3 to add (namespace, deployment, service).
   - storage: 4 to add (account, container, namespace, ConfigMap).
   - monitoring: 2 to add (workspace, diagnostic setting).
   - quota: 4 to add (namespace, quota, limit range, ConfigMap).

   > **Note:** A resource of another component in the plan means that a rule is broken. Fix the file before asking for a review. A change to the core that appears in every plan is a matter for the facilitator.

### Task 3: Review the pull request of a peer

1. **GitHub (browser):** Open the pull request of the next peer in the list (web reviews storage, storage reviews monitoring, monitoring reviews quota, quota reviews web).

2. **GitHub (browser):** Select **Files changed** and check the six rules: only two new files, every name starts with the component name, every variable has a default, only core values are used.

3. **GitHub (browser):** Read the plan comment and compare it with the expected counts above.

4. **GitHub (browser):** Select **Review changes**, write a short comment, and select **Approve** or **Request changes**.

   > **Note:** The ruleset requires one approval from a code owner. The facilitator is a code owner of every component, so a peer review is the second pair of eyes, not a blocker.

## Exercise 4: Merge in any order and apply

The exercise consists of the following tasks:

- Task 1: Merge the pull request
- Task 2: Follow the apply and verify the component

### Task 1: Merge the pull request

1. **GitHub (browser):** When the check passes and the required approval exists, select **Squash and merge** and **Confirm squash and merge**. Delete the branch.

2. **GitHub (browser):** Do not wait for the other peers: the order of the merges does not matter.

   > **Note:** If the branch is behind main, GitHub may show **Update branch**. Updating is safe, because no other pull request touched the own files.

### Task 2: Follow the apply and verify the component

1. **GitHub (browser):** Select the **Actions** tab and open the run of **capstone** started by the merge. When several peers merge at the same time, the runs queue because of the concurrency group **capstone-state**.

2. **GitHub (browser):** Wait for the facilitator to approve the **capstone** environment and for the job **Apply** to finish. Review the step **Show outputs**: the output of the own component has a value, and the outputs of components not merged yet are **null**.

3. **GitHub (browser):** Open the run of **verify** that starts after the apply and review the platform report:

   - web: the namespace **web**, the pod in the state **Running**, and the service with an **EXTERNAL-IP**. Open `http://<EXTERNAL-IP>` and verify that the page shows the team name.
   - storage: the namespace **storage** and the ConfigMap **storage-settings**; the storage account in the Azure resource list.
   - monitoring: the workspace **log-&lt;prefix&gt;-cap** in the Azure resource list. The facilitator can show the audit rows with the query `AKSAuditAdmin | take 10` after a few minutes.
   - quota: the namespace **sandbox** with the ResourceQuota **sandbox-quota** (used and hard values) and the LimitRange **sandbox-defaults**.

4. **GitHub (browser):** Add a comment with the evidence to the merged pull request, for example the relevant lines of the report.

## Exercise 5: Prove that the component is independent

The exercise consists of the following tasks:

- Task 1: Disable the component in a plan-only pull request

### Task 1: Disable the component in a plan-only pull request

1. **Terminal, then Visual Studio Code:** Create a branch, then open the own component file in Visual Studio Code and set the default of `<name>_enabled` to **false**:

   ```bash
   source ~/.devops-capstone-peer.env
   cd "$REPO_DIR"
   git switch main && git pull
   git switch -c test/disable-<name>
   ```

2. **Terminal:** Commit, push, and open a draft pull request:

   ```bash
   git commit -am "Test: disable <name>"
   git push -u origin test/disable-<name>
   gh pr create --draft --fill
   ```

3. **GitHub (browser):** Read the plan comment and verify that it destroys only the resources of the own component, and that the core and the other components show no change.

4. **Terminal:** Close the pull request without merging and delete the branches:

   ```bash
   gh pr close test/disable-<name> --delete-branch
   git switch main && git branch -D test/disable-<name>
   ```

   > **Note:** The facilitator tested the four solution components before the course: all 16 combinations of enabled and disabled components are valid, and all 24 merge orders of the four branches complete without a Git conflict.

## Exercise 6: Clean up

The exercise consists of the following tasks:

- Task 1: Confirm the destroy

### Task 1: Confirm the destroy

1. **GitHub (browser):** When every component is verified, the facilitator runs the workflow **terraform-destroy** and approves it.

2. **GitHub (browser):** Open the run and note the order of the destroy: the Kubernetes objects first, then the Azure components, then the cluster.

3. **GitHub (browser):** Run **verify** manually and note the message that the cluster does not exist.

4. **Terminal:** Delete the local clone and the settings file if they are no longer needed:

   ```bash
   source ~/.devops-capstone-peer.env
   cd ~ && rm -rf "${REPO_DIR:?}"
   rm ~/.devops-capstone-peer.env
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
ount, an invitation to the team repository from the facilitator, and the full name of that repository (for example **cecomsalab/aksdemo**). The facilitator prepares the repository with the **Lab 10 - Facilitator Guide**.
- Git, Terraform 1.9 or later, the GitHub CLI, and Visual Studio Code. Exercise 1, Task 1 lists the installation commands.
- No Azure credentials are needed: the pipeline uses the service principal of the facilitator.

## Objectives

This lab covers the following objectives:

- Work in one shared repository with one Terraform state and one pipeline
- Build an optional component in an own file that never conflicts with the components of other peers
- Review the pull request of a peer with the plan comment and the checklist
- Merge in any order and follow the apply through the environment approval
- Verify the platform with the read-only kubectl report
- Prove that a component can be removed without affecting the others

A team of three or four peers and a facilitator builds one small Azure Kubernetes Service (AKS) platform. The facilitator owns the core: the AKS cluster, the providers, the pipeline, and the secrets. Each peer owns one component in one new file. The components follow six rules, so the pull requests can be merged and applied in any order, and the result is always the same.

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

- **One new file per component**: `infra/component-<name>.tf` and `docs/components/<name>.md`. Shared files are never edited.
- **Every name starts with the component name**: variables, locals, resources, and outputs, for example `web_enabled` and `kubernetes_service_v1.web`.
- **Every variable has a default value**, so no shared values file changes.
- **Only core values are used**: `local.location`, `local.tags`, `local.core_name`, `data.azurerm_resource_group.team`, `azurerm_kubernetes_cluster.main`, and `random_string.suffix`.
- **No reference to another component**, so any subset of components is valid.
- **Kubernetes objects live in the own namespace** of the component.

## Where the steps happen

- Each step starts with the place where it happens: **Terminal** (Git Bash on Windows, Terminal on macOS, or a Linux shell), **GitHub (browser)** (the team repository on github.com, signed in with the own account), or **Visual Studio Code** (the editor, opened on the repository folder).
- The terminal commands work in Bash, Git Bash, and zsh. Each task starts with the commands that it needs, so it also works in a new terminal.

## Exercise 1: Join the team repository

The exercise consists of the following tasks:

- Task 1: Install and sign in to the tools
- Task 2: Accept the invitation and clone the repository
- Task 3: Review the shared files
- Task 4: Read the platform report

### Task 1: Install and sign in to the tools

1. **Terminal:** Install the tools that are missing with the commands for the operating system:

   ```bash
   # Windows (PowerShell)
   winget install --exact --id Git.Git
   winget install --exact --id HashiCorp.Terraform
   winget install --exact --id GitHub.cli
   winget install --exact --id Microsoft.VisualStudioCode

   # macOS (Homebrew)
   brew install git gh
   brew tap hashicorp/tap && brew install hashicorp/tap/terraform
   brew install --cask visual-studio-code
   ```

   > **Note:** On Linux, install Terraform from https://developer.hashicorp.com/terraform/install and the GitHub CLI from https://github.com/cli/cli#installation. No Azure CLI is needed for this lab.

2. **Terminal:** Close and open the terminal again. On Windows, open **Git Bash** from the Start menu and use it for every command in this lab. Verify the versions:

   ```bash
   git --version
   terraform version
   gh --version
   ```

3. **Terminal:** Sign in to GitHub (select **GitHub.com**, **HTTPS**, **Yes** to authenticate Git, and **Login with a web browser**), and set the name and e-mail address of the commits:

   ```bash
   gh auth login
   git config --global user.name "First Last"
   git config --global user.email "<e-mail-of-the-github-account>"
   ```

### Task 2: Accept the invitation and clone the repository

1. **GitHub (browser):** Open the invitation e-mail or **https://github.com/notifications** and select **Accept invitation** for the team repository.

2. **Terminal:** Store two settings in the file **\~/.devops-capstone-peer.env**: **TEAM_REPO**, the full name of the team repository in the form owner/name, and **REPO_DIR**, the local folder for the clone. Replace the example values when the facilitator gives another repository name or when the clone should live in another folder:

   ```bash
   printf '%s\n' \
     'export TEAM_REPO="cecomsalab/aksdemo"' \
     'export REPO_DIR="$HOME/source/aksdemo"' >> ~/.devops-capstone-peer.env
   source ~/.devops-capstone-peer.env && echo "$TEAM_REPO into $REPO_DIR"
   ```

3. **Terminal:** Clone the repository into that folder and open it in Visual Studio Code:

   ```bash
   gh repo clone "$TEAM_REPO" "$REPO_DIR"
   cd "$REPO_DIR"
   code .
   ```

   > **Note:** When a setting appears twice in the file, the last line wins. `code ~/.devops-capstone-peer.env` opens the file for changes.

### Task 3: Review the shared files

1. **Visual Studio Code:** Review the following files and note who owns them:

   - **infra/core.tf**: the AKS cluster `aks-<prefix>-cap` with one node, the Free tier, a system-assigned identity, and Azure CNI overlay. It also defines `local.core_name`, `local.location`, and `local.tags`.
   - **infra/providers.tf**: the kubernetes provider reads the connection from the cluster, so every Kubernetes object waits for the cluster automatically.
   - **.github/CODEOWNERS**: each component file is owned by one peer and the facilitator.
   - **.github/workflows/terraform.yml**: on a pull request, fmt, validate, offline tests, and a plan comment; on main, the same plan and an apply after the approval on the **capstone** environment.
   - **.github/pull_request_template.md**: the checklist of the six rules.
   - **templates/component-example.tf**: the starting point of every component.

2. **Terminal:** Verify the own access to the repository and the rules that protect **main**. Run the commands in the repository folder; `gh api` fills in `{owner}` and `{repo}` from the clone:

   ```bash
   source ~/.devops-capstone-peer.env
   cd "$REPO_DIR"
   gh api 'repos/{owner}/{repo}' --jq .permissions
   gh api 'repos/{owner}/{repo}/rules/branches/main' --jq '.[].type'
   ```

3. **Terminal:** Compare the output with the expected values:

   - **permissions**: `"push": true` and `"admin": false`. Peers push branches and open pull requests; only the facilitator changes the repository settings, so the **Settings** tab does not appear on the repository page.
   - **rules on main**: `deletion`, `non_fast_forward`, `pull_request`, and `required_status_checks`. Direct pushes to **main** are rejected; every change goes through a pull request that needs an approval and the check **Plan**.

   > **Note:** If the rules list is empty, the facilitator has not created the ruleset yet (Exercise 4 of the facilitator guide).

### Task 4: Read the platform report

1. **GitHub (browser):** Select the **Actions** tab and open the latest run of **verify**. If no run exists, select **verify** &gt; **Run workflow**.

2. **GitHub (browser):** On the run summary page, review the **Platform report**: the command `kubectl get nodes` shows one node with the status **Ready**, and no namespace is managed by Terraform until the first component is merged.

   > **Note:** The verify workflow signs in with the service principal and runs only read commands. Changes to the cluster always go through Terraform and the pipeline.

## Exercise 2: Build the component

The exercise consists of the following tasks:

- Task 1: Create the branch and the file
- Task 2: Learn the parts of a Terraform file
- Task 3: Build the component
- Task 4: Document the component
- Task 5: Run the checks locally

> **Note:** Every command of Exercises 2 to 5 runs from the root of the local repository, the folder in the setting **REPO_DIR** that contains **infra** and **.github**. Each task starts with `source ~/.devops-capstone-peer.env` and `cd "$REPO_DIR"`, so each task also works in a new terminal. The sign-in of the GitHub CLI stays valid in every terminal. The commands work in Bash, Git Bash, and zsh.

### Task 1: Create the branch and the file

1. **Terminal:** Create a branch from the latest main. Replace `<name>` with the component name (**web**, **storage**, **monitoring**, or **quota**):

   ```bash
   source ~/.devops-capstone-peer.env
   cd "$REPO_DIR"
   git switch main && git pull
   git switch -c feature/<name>
   cp templates/component-example.tf infra/component-<name>.tf
   ```

2. **Visual Studio Code:** Open **infra/component-&lt;name&gt;.tf** and replace every `example` with the component name. Use **Edit** &gt; **Replace** (**Ctrl+H**) with **Match Case** selected.

3. **Terminal:** Verify that no `example` remains:

   ```bash
   grep -n example infra/component-<name>.tf
   ```

### Task 2: Learn the parts of a Terraform file

A Terraform file is a list of blocks, and every block describes one thing: an input, a calculated value, an object in Azure or Kubernetes, or an output. The file copied from the template already has five blocks. This task explains them with the web component as the example; the other components have the same blocks with their own name.

The components use only a few pieces of syntax:

| Piece | Example | Rule |
|---|---|---|
| Argument | `name = "web"` | A name, an equal sign, and a value |
| Nested block | `metadata { ... }` | A name and braces; no equal sign |
| Text (string) | `"web"` | Always in double quotes |
| Number, true or false | `1`, `true` | No quotes |
| Map | `{ cpu = "50m", memory = "64Mi" }` | Pairs of key and value; commas only inside a map |
| Value inside text | `"log-${local.core_name}"` | `${...}` inserts a value into a string |
| Comment | `# text` | Ignored by Terraform |

1. **Visual Studio Code:** Open **infra/component-&lt;name&gt;.tf** and find the five blocks of the template, from top to bottom:

   - `variable "<name>_enabled"`: an input with a default value. It switches the whole component on or off.
   - `locals`: values calculated inside the file. `<name>_count` is **1** when the component is on and **0** when it is off.
   - `resource "kubernetes_namespace_v1" "<name>"`: a namespace in the cluster, the home of the Kubernetes objects of the component.
   - `resource "kubernetes_config_map_v1" "<name>"`: a ConfigMap, a small set of settings in that namespace.
   - `output "<name>_namespace"`: a value that Terraform prints after the apply.
   - The lines that start with `#` are comments with the six rules. Terraform ignores them.

2. **Visual Studio Code:** Read the parts of one block. The namespace block of the template, with each part explained in a comment above it:

   ```hcl
   # Block type: resource. Resource type: kubernetes_namespace_v1. Local name: web.
   resource "kubernetes_namespace_v1" "web" {
     # Argument: a name, an equal sign, and a value.
     count = local.web_count

     # Nested block: a name and braces, no equal sign.
     metadata {
       name   = "web"
       labels = { component = "web", managed_by = "terraform" }
     }
   }
   ```

3. **Visual Studio Code:** Learn the four ideas that every component uses:

   - **Resource type and local name**: `kubernetes_namespace_v1` is the kind of object, defined by the provider; `web` is the name of the block inside Terraform. The local name is always the component name (rule 2). The name in Kubernetes or Azure is a separate argument, for example `name = "web"`.
   - **count**: `count = local.web_count` creates the object once when `web_enabled` is true and zero times when it is false. Every resource of a component starts with this line, so the switch turns off the whole component.
   - **References with [0]**: because of `count`, Terraform keeps each object in a list, so another block reads it with `[0]`, for example `kubernetes_namespace_v1.web[0].metadata[0].name`. `metadata` is a nested block, and nested blocks are lists too, hence the second `[0]`.
   - **var, local, and core values**: `var.web_enabled` reads a variable, and `local.web_count` reads a local. The values of the core in **core.tf** and **variables.tf**, such as `local.location`, `local.tags`, `var.prefix`, and `var.team_name`, are available in every component file (rule 4).

4. **Terminal:** Prepare Terraform once and check the starting file. `init` downloads the providers without connecting to Azure, and `validate` checks the syntax and the references:

   ```bash
   source ~/.devops-capstone-peer.env
   cd "$REPO_DIR"
   terraform -chdir=infra init -backend=false -input=false
   terraform -chdir=infra validate
   ```

5. **Terminal:** Verify the message **Success! The configuration is valid.**

### Task 3: Build the component

The following sections build each component block by block. Follow only the section of the assigned component. Every step names where the new block goes and shows its complete code.

1. **Terminal:** Keep this check at hand and run it after every step, once the file is saved (**Ctrl+S**, or **Cmd+S** on macOS). `fmt` fixes the spacing, and `validate` reports typing errors with the line number of the file:

   ```bash
   source ~/.devops-capstone-peer.env
   cd "$REPO_DIR"
   terraform -chdir=infra fmt
   terraform -chdir=infra validate
   ```

2. **Visual Studio Code:** Go to the section of the assigned component below: web, storage, monitoring, or quota.

   > **Note:** The finished file of each component is in **solution/infra/component-&lt;name&gt;.tf**. Use it to compare when an error is hard to find, not as a shortcut: every block is explained in the steps.

### Component web (peer 1)

The web component runs a small public web page: a namespace, a deployment that keeps the pod running, and a service of type LoadBalancer that gives the page a public IP address.

1. **Visual Studio Code:** Delete two blocks of the template that the web component does not use: `resource "kubernetes_config_map_v1" "web"` and `output "web_namespace"` at the end of the file. Keep `variable "web_enabled"`, `locals`, and `resource "kubernetes_namespace_v1" "web"`.

2. **Visual Studio Code:** Below the block `variable "web_enabled"`, add the two inputs of the component: the number of pods and the container image. Every variable has a description, a type, and a default value (rule 3):

   ```hcl
   variable "web_replicas" {
     description = "Number of web pods."
     type        = number
     default     = 1
   }

   variable "web_image" {
     description = "Container image of the web page."
     type        = string
     default     = "mcr.microsoft.com/azuredocs/aks-helloworld:v1"
   }
   ```

3. **Visual Studio Code:** Replace the block `locals` with the following one. The new local `web_labels` holds the labels that the service uses to find the pods of the deployment:

   ```hcl
   locals {
     web_count  = var.web_enabled ? 1 : 0
     web_labels = { app = "web", component = "web" }
   }
   ```

4. **Visual Studio Code:** Leave the namespace block of the template as it is. It already creates the namespace **web**, where every Kubernetes object of the component lives (rule 6).

   ```hcl
   resource "kubernetes_namespace_v1" "web" {
     count = local.web_count

     metadata {
       name   = "web"
       labels = { component = "web", managed_by = "terraform" }
     }
   }
   ```

5. **Visual Studio Code:** Below the namespace block, add the deployment. Read it from the outside in: `metadata` names the deployment and places it in the namespace, `spec` &gt; `template` describes each pod, and `container` describes the web server inside the pod. `${var.team_name}` inserts the team name into the page title:

   ```hcl
   resource "kubernetes_deployment_v1" "web" {
     count = local.web_count

     metadata {
       name      = "web"
       namespace = kubernetes_namespace_v1.web[0].metadata[0].name
       labels    = local.web_labels
     }

     spec {
       replicas = var.web_replicas

       selector {
         match_labels = local.web_labels
       }

       template {
         metadata {
           labels = local.web_labels
         }

         spec {
           container {
             name  = "web"
             image = var.web_image

             port {
               container_port = 80
             }

             env {
               name  = "TITLE"
               value = "DevOps course capstone: ${var.team_name}"
             }

             resources {
               requests = { cpu = "50m", memory = "64Mi" }
               limits   = { cpu = "250m", memory = "128Mi" }
             }
           }
         }
       }
     }
   }
   ```

6. **Visual Studio Code:** Below the deployment, add the service. `type = "LoadBalancer"` gives the page a public IP address, and `selector` sends the traffic to the pods that carry the web labels:

   ```hcl
   resource "kubernetes_service_v1" "web" {
     count = local.web_count

     metadata {
       name      = "web"
       namespace = kubernetes_namespace_v1.web[0].metadata[0].name
     }

     spec {
       selector = local.web_labels
       type     = "LoadBalancer"

       port {
         port        = 80
         target_port = 80
       }
     }
   }
   ```

7. **Visual Studio Code:** At the end of the file, add the output. It builds the address of the page from the public IP address of the service. `try(..., null)` returns null instead of an error while the IP address is not assigned yet or when the component is disabled:

   ```hcl
   output "web_url" {
     description = "Public URL of the web page (null when the component is disabled)."
     value       = try("http://${kubernetes_service_v1.web[0].status[0].load_balancer[0].ingress[0].ip}", null)
   }
   ```

8. **Terminal:** Run the check and verify **Success! The configuration is valid.** Then continue with Task 4:

   ```bash
   source ~/.devops-capstone-peer.env
   cd "$REPO_DIR"
   terraform -chdir=infra fmt
   terraform -chdir=infra validate
   ```

### Component storage (peer 2)

The storage component creates an Azure storage account with a blob container, and publishes the names of both in a ConfigMap inside its own namespace.

1. **Visual Studio Code:** Delete two blocks of the template: `resource "kubernetes_config_map_v1" "storage"` and `output "storage_namespace"` at the end of the file. The steps below add a new ConfigMap and a new output. Keep `variable "storage_enabled"`, `locals`, and `resource "kubernetes_namespace_v1" "storage"`.

2. **Visual Studio Code:** Below the block `variable "storage_enabled"`, add the input for the name of the blob container. It has a description, a type, and a default value (rule 3):

   ```hcl
   variable "storage_container_name" {
     description = "Name of the blob container."
     type        = string
     default     = "appdata"
   }
   ```

3. **Visual Studio Code:** Leave the namespace block of the template as it is. It already creates the namespace **storage** for the ConfigMap of the component (rule 6).

   ```hcl
   resource "kubernetes_namespace_v1" "storage" {
     count = local.storage_count

     metadata {
       name   = "storage"
       labels = { component = "storage", managed_by = "terraform" }
     }
   }
   ```

4. **Visual Studio Code:** Below the namespace block, add the storage account. A storage account name must be unique in Azure and have 3 to 24 lowercase letters and numbers, so the name joins `st`, the prefix of the team, the word `data`, and the random suffix of the core with `${...}`. The resource group, the location, and the tags come from the core (rule 4):

   ```hcl
   resource "azurerm_storage_account" "storage" {
     count = local.storage_count

     name                            = "st${var.prefix}data${random_string.suffix.result}"
     resource_group_name             = data.azurerm_resource_group.team.name
     location                        = local.location
     account_tier                    = "Standard"
     account_replication_type        = "LRS"
     min_tls_version                 = "TLS1_2"
     allow_nested_items_to_be_public = false
     tags                            = merge(local.tags, { component = "storage" })
   }
   ```

5. **Visual Studio Code:** Below the storage account, add the blob container. `azurerm_storage_account.storage[0].id` reads the ID of the account above; `[0]` is needed because `count` turns every resource into a list:

   ```hcl
   resource "azurerm_storage_container" "storage" {
     count = local.storage_count

     name                  = var.storage_container_name
     storage_account_id    = azurerm_storage_account.storage[0].id
     container_access_type = "private"
   }
   ```

6. **Visual Studio Code:** Below the container, add the ConfigMap. A ConfigMap hands settings to the applications of a namespace. This one holds only names and addresses, never keys or connection strings:

   ```hcl
   # Non secret settings only. Keys and connection strings never go into a ConfigMap.
   resource "kubernetes_config_map_v1" "storage" {
     count = local.storage_count

     metadata {
       name      = "storage-settings"
       namespace = kubernetes_namespace_v1.storage[0].metadata[0].name
     }

     data = {
       account_name  = azurerm_storage_account.storage[0].name
       blob_endpoint = azurerm_storage_account.storage[0].primary_blob_endpoint
       container     = var.storage_container_name
     }
   }
   ```

7. **Visual Studio Code:** At the end of the file, add the output. `try(..., null)` returns null instead of an error when the component is disabled:

   ```hcl
   output "storage_account_name" {
     description = "Name of the storage account (null when the component is disabled)."
     value       = try(azurerm_storage_account.storage[0].name, null)
   }
   ```

8. **Terminal:** Run the check and verify **Success! The configuration is valid.** Then continue with Task 4:

   ```bash
   source ~/.devops-capstone-peer.env
   cd "$REPO_DIR"
   terraform -chdir=infra fmt
   terraform -chdir=infra validate
   ```

### Component monitoring (peer 3)

The monitoring component creates a Log Analytics workspace and sends the audit log and the metrics of the AKS cluster to it. It creates Azure resources only, no Kubernetes objects.

1. **Visual Studio Code:** Delete three blocks of the template, because the component creates no Kubernetes objects: `resource "kubernetes_namespace_v1" "monitoring"`, `resource "kubernetes_config_map_v1" "monitoring"`, and `output "monitoring_namespace"`. Keep `variable "monitoring_enabled"` and `locals`.

2. **Visual Studio Code:** Below the block `variable "monitoring_enabled"`, add the input for the number of days that the logs are kept. It has a description, a type, and a default value (rule 3):

   ```hcl
   variable "monitoring_retention_days" {
     description = "Days that the logs are kept."
     type        = number
     default     = 30
   }
   ```

3. **Visual Studio Code:** Below the block `locals`, add the Log Analytics workspace, the place where the logs are stored. The name uses `${local.core_name}` from the core, for example **log-aksdemo-cap**. `daily_quota_gb = 0.5` stops the intake after 0.5 GB per day, a cost guard for the lab:

   ```hcl
   resource "azurerm_log_analytics_workspace" "monitoring" {
     count = local.monitoring_count

     name                = "log-${local.core_name}"
     location            = local.location
     resource_group_name = data.azurerm_resource_group.team.name
     sku                 = "PerGB2018"
     retention_in_days   = var.monitoring_retention_days
     daily_quota_gb      = 0.5 # cost guard for the lab
     tags                = merge(local.tags, { component = "monitoring" })
   }
   ```

4. **Visual Studio Code:** Below the workspace, add the diagnostic setting, which connects the cluster to the workspace. `target_resource_id` reads the ID of the cluster from **core.tf** (rule 4). `enabled_log` and `enabled_metric` are nested blocks that choose what is sent:

   ```hcl
   # A separate resource: the cluster definition in core.tf does not change.
   resource "azurerm_monitor_diagnostic_setting" "monitoring" {
     count = local.monitoring_count

     name                       = "diag-aks-to-log"
     target_resource_id         = azurerm_kubernetes_cluster.main.id
     log_analytics_workspace_id = azurerm_log_analytics_workspace.monitoring[0].id

     enabled_log {
       category = "kube-audit-admin"
     }

     enabled_metric {
       category = "AllMetrics"
     }
   }
   ```

5. **Visual Studio Code:** At the end of the file, add the output. `try(..., null)` returns null instead of an error when the component is disabled:

   ```hcl
   output "monitoring_workspace_name" {
     description = "Name of the Log Analytics workspace (null when the component is disabled)."
     value       = try(azurerm_log_analytics_workspace.monitoring[0].name, null)
   }
   ```

6. **Terminal:** Run the check and verify **Success! The configuration is valid.** Then continue with Task 4:

   ```bash
   source ~/.devops-capstone-peer.env
   cd "$REPO_DIR"
   terraform -chdir=infra fmt
   terraform -chdir=infra validate
   ```

### Component quota (peer 4)

The quota component creates a sandbox namespace with limits: a ResourceQuota caps the total use of the namespace, a LimitRange gives defaults to containers, and a ConfigMap holds team information.

1. **Visual Studio Code:** Delete the block `resource "kubernetes_config_map_v1" "quota"` of the template; step 6 adds a new ConfigMap. Keep `variable "quota_enabled"`, `locals`, the namespace block, and `output "quota_namespace"` at the end of the file.

2. **Visual Studio Code:** Below the block `variable "quota_enabled"`, add the input for the maximum number of pods. The type is **string**, because Kubernetes writes quantities as text, for example `"10"` or `"500m"`:

   ```hcl
   variable "quota_max_pods" {
     description = "Maximum number of pods in the sandbox namespace."
     type        = string
     default     = "10"
   }
   ```

3. **Visual Studio Code:** In the namespace block, change `name = "quota"` to `name = "sandbox"`. The local name of the block stays **quota** (rule 2); only the name in Kubernetes changes. The block then reads:

   ```hcl
   resource "kubernetes_namespace_v1" "quota" {
     count = local.quota_count

     metadata {
       name   = "sandbox"
       labels = { component = "quota", managed_by = "terraform" }
     }
   }
   ```

4. **Visual Studio Code:** Below the namespace block, add the ResourceQuota, which caps the total use of the namespace. Keys with a dot, such as `"requests.cpu"`, need quotes:

   ```hcl
   resource "kubernetes_resource_quota_v1" "quota" {
     count = local.quota_count

     metadata {
       name      = "sandbox-quota"
       namespace = kubernetes_namespace_v1.quota[0].metadata[0].name
     }

     spec {
       hard = {
         pods              = var.quota_max_pods
         "requests.cpu"    = "500m"
         "requests.memory" = "512Mi"
         "limits.cpu"      = "1"
         "limits.memory"   = "1Gi"
       }
     }
   }
   ```

5. **Visual Studio Code:** Below the ResourceQuota, add the LimitRange. It gives default requests and limits to containers that set none, so such pods still fit into the quota:

   ```hcl
   # Pods without requests and limits receive these defaults.
   resource "kubernetes_limit_range_v1" "quota" {
     count = local.quota_count

     metadata {
       name      = "sandbox-defaults"
       namespace = kubernetes_namespace_v1.quota[0].metadata[0].name
     }

     spec {
       limit {
         type            = "Container"
         default         = { cpu = "100m", memory = "128Mi" }
         default_request = { cpu = "50m", memory = "64Mi" }
       }
     }
   }
   ```

6. **Visual Studio Code:** Above the output at the end of the file, add the ConfigMap with the team information. `var.team_name` comes from the shared variables of the core:

   ```hcl
   resource "kubernetes_config_map_v1" "quota" {
     count = local.quota_count

     metadata {
       name      = "team-info"
       namespace = kubernetes_namespace_v1.quota[0].metadata[0].name
     }

     data = {
       team    = var.team_name
       purpose = "Sandbox for experiments inside fixed limits"
     }
   }
   ```

7. **Visual Studio Code:** Leave the output of the template as it is. It already returns the name of the namespace, or null when the component is disabled.

   ```hcl
   output "quota_namespace" {
     description = "Namespace of the quota component (null when disabled)."
     value       = try(kubernetes_namespace_v1.quota[0].metadata[0].name, null)
   }
   ```

8. **Terminal:** Run the check and verify **Success! The configuration is valid.** Then continue with Task 4:

   ```bash
   source ~/.devops-capstone-peer.env
   cd "$REPO_DIR"
   terraform -chdir=infra fmt
   terraform -chdir=infra validate
   ```

### Task 4: Document the component

1. **Visual Studio Code:** Create **docs/components/&lt;name&gt;.md** with the five sections listed in **docs/components/README.md**: purpose, resources and objects, variables and defaults, verification, and estimated cost.

2. **Visual Studio Code:** Compare the result with **solution/docs/components/&lt;name&gt;.md**.

### Task 5: Run the checks locally

1. **Terminal:** Run the same checks as the pipeline from the root of the local repository, the folder that contains **infra**. The option `-chdir=infra` runs each command in the **infra** subfolder; no backend and no Azure credentials are needed:

   ```bash
   source ~/.devops-capstone-peer.env
   cd "$REPO_DIR"
   terraform -chdir=infra fmt -recursive
   terraform -chdir=infra init -backend=false -input=false
   terraform -chdir=infra validate
   terraform -chdir=infra test
   ```

2. **Visual Studio Code:** Fix every error before pushing. The test **core_names** applies the whole configuration, including the new component, against mocked providers.

3. **Terminal:** Verify that only the two own files changed:

   ```bash
   git status --short
   ```

   > **Important:** If `git status` shows a change to a shared file, undo it with `git restore <file>`. A change to a shared file is the only way to create a merge conflict in this repository.

## Exercise 3: Open and review pull requests

The exercise consists of the following tasks:

- Task 1: Open the pull request
- Task 2: Review the plan of the own component
- Task 3: Review the pull request of a peer

### Task 1: Open the pull request

1. **Terminal:** Commit and push the branch, and create the pull request. GitHub fills the description with the checklist of the template:

   ```bash
   source ~/.devops-capstone-peer.env
   cd "$REPO_DIR"
   git add infra/component-<name>.tf docs/components/<name>.md
   git commit -m "Add <name> component"
   git push -u origin feature/<name>
   gh pr create --title "Add <name> component" \
     --body-file .github/pull_request_template.md
   ```

2. **GitHub (browser):** Open the pull request in the browser (`gh pr view --web`), fill in the name and the owner, and select each checklist item after checking it.

3. **GitHub (browser):** Note that GitHub requested reviews from the code owners of the files automatically.

### Task 2: Review the plan of the own component

1. **GitHub (browser):** Wait for the check **capstone / Plan** and open the plan comment.

2. **GitHub (browser):** Verify that every resource in the plan belongs to the own component, and that the summary shows **0 to change, 0 to destroy**:

   - web: 3 to add (namespace, deployment, service).
   - storage: 4 to add (account, container, namespace, ConfigMap).
   - monitoring: 2 to add (workspace, diagnostic setting).
   - quota: 4 to add (namespace, quota, limit range, ConfigMap).

   > **Note:** A resource of another component in the plan means that a rule is broken. Fix the file before asking for a review. A change to the core that appears in every plan is a matter for the facilitator.

### Task 3: Review the pull request of a peer

1. **GitHub (browser):** Open the pull request of the next peer in the list (web reviews storage, storage reviews monitoring, monitoring reviews quota, quota reviews web).

2. **GitHub (browser):** Select **Files changed** and check the six rules: only two new files, every name starts with the component name, every variable has a default, only core values are used.

3. **GitHub (browser):** Read the plan comment and compare it with the expected counts above.

4. **GitHub (browser):** Select **Review changes**, write a short comment, and select **Approve** or **Request changes**.

   > **Note:** The ruleset requires one approval from a code owner. The facilitator is a code owner of every component, so a peer review is the second pair of eyes, not a blocker.

## Exercise 4: Merge in any order and apply

The exercise consists of the following tasks:

- Task 1: Merge the pull request
- Task 2: Follow the apply and verify the component

### Task 1: Merge the pull request

1. **GitHub (browser):** When the check passes and the required approval exists, select **Squash and merge** and **Confirm squash and merge**. Delete the branch.

2. **GitHub (browser):** Do not wait for the other peers: the order of the merges does not matter.

   > **Note:** If the branch is behind main, GitHub may show **Update branch**. Updating is safe, because no other pull request touched the own files.

### Task 2: Follow the apply and verify the component

1. **GitHub (browser):** Select the **Actions** tab and open the run of **capstone** started by the merge. When several peers merge at the same time, the runs queue because of the concurrency group **capstone-state**.

2. **GitHub (browser):** Wait for the facilitator to approve the **capstone** environment and for the job **Apply** to finish. Review the step **Show outputs**: the output of the own component has a value, and the outputs of components not merged yet are **null**.

3. **GitHub (browser):** Open the run of **verify** that starts after the apply and review the platform report:

   - web: the namespace **web**, the pod in the state **Running**, and the service with an **EXTERNAL-IP**. Open `http://<EXTERNAL-IP>` and verify that the page shows the team name.
   - storage: the namespace **storage** and the ConfigMap **storage-settings**; the storage account in the Azure resource list.
   - monitoring: the workspace **log-&lt;prefix&gt;-cap** in the Azure resource list. The facilitator can show the audit rows with the query `AKSAuditAdmin | take 10` after a few minutes.
   - quota: the namespace **sandbox** with the ResourceQuota **sandbox-quota** (used and hard values) and the LimitRange **sandbox-defaults**.

4. **GitHub (browser):** Add a comment with the evidence to the merged pull request, for example the relevant lines of the report.

## Exercise 5: Prove that the component is independent

The exercise consists of the following tasks:

- Task 1: Disable the component in a plan-only pull request

### Task 1: Disable the component in a plan-only pull request

1. **Terminal, then Visual Studio Code:** Create a branch, then open the own component file in Visual Studio Code and set the default of `<name>_enabled` to **false**:

   ```bash
   source ~/.devops-capstone-peer.env
   cd "$REPO_DIR"
   git switch main && git pull
   git switch -c test/disable-<name>
   ```

2. **Terminal:** Commit, push, and open a draft pull request:

   ```bash
   git commit -am "Test: disable <name>"
   git push -u origin test/disable-<name>
   gh pr create --draft --fill
   ```

3. **GitHub (browser):** Read the plan comment and verify that it destroys only the resources of the own component, and that the core and the other components show no change.

4. **Terminal:** Close the pull request without merging and delete the branches:

   ```bash
   gh pr close test/disable-<name> --delete-branch
   git switch main && git branch -D test/disable-<name>
   ```

   > **Note:** The facilitator tested the four solution components before the course: all 16 combinations of enabled and disabled components are valid, and all 24 merge orders of the four branches complete without a Git conflict.

## Exercise 6: Clean up

The exercise consists of the following tasks:

- Task 1: Confirm the destroy

### Task 1: Confirm the destroy

1. **GitHub (browser):** When every component is verified, the facilitator runs the workflow **terraform-destroy** and approves it.

2. **GitHub (browser):** Open the run and note the order of the destroy: the Kubernetes objects first, then the Azure components, then the cluster.

3. **GitHub (browser):** Run **verify** manually and note the message that the cluster does not exist.

4. **Terminal:** Delete the local clone and the settings file if they are no longer needed:

   ```bash
   source ~/.devops-capstone-peer.env
   cd ~ && rm -rf "${REPO_DIR:?}"
   rm ~/.devops-capstone-peer.env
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
