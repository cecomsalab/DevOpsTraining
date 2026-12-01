# Lab 08 - Terraform Pipelines with Azure DevOps

**Estimated timing:** 100 minutes

## Prerequisites

- Completion of **Lab 01B** (the organization **devops-\<student\>** and the project **DevOpsCourse** exist) and **Lab 05** (the state storage account exists).
- The values file **~/.devops-lab-values.env** from Lab 07, or the lab values: subscription ID and name, tenant ID, client ID, client secret, resource group, and state storage account.
- One of the following terminals:
  - **Bash**: **Terminal** on macOS, a Linux shell, or **Git Bash** on Windows.
  - **PowerShell**: **Windows PowerShell 5.1** or **PowerShell 7** on Windows.
- The lab files folder **labfiles/lab08**.

## Objectives

This lab covers the following objectives:

- Push a repository to Azure Repos
- Create an Azure Resource Manager service connection with a service principal
- Store pipeline values in a variable group
- Protect deployments with an environment approval
- Run a multi-stage YAML pipeline with a step template and a deployment job
- Validate pull requests with a build validation branch policy
- Destroy the resources with a parameterized manual pipeline

The Terraform code in **infra** is the same design as in Lab 07 (a virtual network, subnets created with for_each, and a storage account), with the state key **lab08.tfstate**. The lab shows how Azure DevOps implements the same delivery flow that GitHub Actions implemented in Lab 07.

## Choose your shell

Most of this lab runs in the Azure DevOps portal. The **git** and **az** commands are the same in every shell. When the commands differ, each step shows a **Bash** block and a **PowerShell** block. Run only the block for your shell.

| Action | Bash (macOS, Linux, Git Bash) | PowerShell (Windows) |
|---|---|---|
| Copy a folder | `cp -r source target` | `Copy-Item -Recurse -Force source target` |
| Home folder in a path | `~/source` | `"$HOME/source"` |
| Run two commands in a row | `command1 && command2` | Run each command on its own line |

## Exercise 1: Prepare the Azure DevOps project

The exercise consists of the following tasks:

- Task 1: Verify the parallel jobs
- Task 2: Create the repository and push the code

### Task 1: Verify the parallel jobs

1. Navigate to **https://dev.azure.com/devops-\<student\>** and sign in with the course user account.

2. Select **Organization settings** (lower left corner) > **Pipelines** > **Parallel jobs**.

3. Verify that **Microsoft-hosted** shows at least **1** parallel job for private projects.

    > [!NOTE]
    > The organization is billed through the Azure subscription linked in Lab 01B. If the value is 0, select **Billing**, set **MS Hosted CI/CD** paid parallel jobs to **1**, and select **Save**, or ask the instructor.

### Task 2: Create the repository and push the code

1. Open the **DevOpsCourse** project and select **Repos**. In the repository list at the top of the page, select **New repository**.

2. Enter **devops-lab08** as the name, clear **Add a README**, and select **Create**.

3. Copy the clone URL shown on the page. It has the form **https://dev.azure.com/devops-\<student\>/DevOpsCourse/_git/devops-lab08**.

4. In a terminal, copy the lab files to a working folder. Replace **\<path-to\>** with the location of the lab files:

    **Bash**

    ```bash
    mkdir -p ~/source
    cp -r <path-to>/labfiles/lab08 ~/source/devops-lab08
    cd ~/source/devops-lab08
    ```

    **PowerShell**

    ```powershell
    New-Item -ItemType Directory -Force -Path "$HOME/source" | Out-Null
    Copy-Item -Recurse -Force <path-to>/labfiles/lab08 "$HOME/source/devops-lab08"
    Set-Location "$HOME/source/devops-lab08"
    ```

5. Create the local repository and push it. Replace **student01** in the URL with the student name. These commands are the same in both shells:

    ```bash
    git init -b main
    git add .
    git commit -m "Add lab 08 files"
    git remote add origin https://dev.azure.com/devops-student01/DevOpsCourse/_git/devops-lab08
    git push -u origin main
    ```

6. When the Git Credential Manager opens a browser window, sign in with the course user account.

    > [!NOTE]
    > If no browser window appears, select **Clone** > **Generate Git Credentials** on the repository page and use the generated password once. Git for Windows includes the Git Credential Manager; on macOS and Linux it is installed separately.

7. Refresh the **Files** page and verify the folders **infra** and **pipelines** and the two pipeline files.

## Exercise 2: Create the service connection, the variable group, and the environment

The exercise consists of the following tasks:

- Task 1: Create the service connection
- Task 2: Create the variable group
- Task 3: Create the environment with an approval

### Task 1: Create the service connection

1. Select **Project settings** (lower left corner) > **Service connections** > **New service connection** (or **Create service connection**).

2. Select **Azure Resource Manager** and **Next**.

3. For **Identity type**, select **App registration or managed identity (manual)**. For **Credential**, select **Secret**.

4. Enter the following values:

    - **Environment**: Azure Cloud; **Scope level**: Subscription.
    - **Subscription Id** and **Subscription Name**: the values of the course subscription. To display them, run `az account show --query "{id:id, name:name}"` in either shell.
    - **Application (client) ID**, **Directory (tenant) ID**, and **Client secret**: the values of the service principal **sp-devops-\<student\>**.
    - **Service connection name**: **sc-azure-lab08**.
    - **Security**: keep **Grant access permission to all pipelines** cleared.

5. Open the menu next to **Verify and save** and select **Save without verification**.

    > [!NOTE]
    > Verification reads the whole subscription, and the service principal has Contributor only on the resource group, so verification fails. The pipeline works, because it only uses the resource group.

### Task 2: Create the variable group

1. Select **Pipelines** > **Library** > **+ Variable group**.

2. Enter **lab08-terraform** as the **Variable group name** and add the following variables:

    - **RESOURCE_GROUP**: **rg-student01-usa**
    - **PREFIX**: **student01**
    - **TF_STATE_ACCOUNT**: the name of the state storage account from Lab 05

3. Select **Save**.

    > [!NOTE]
    > None of these values is secret. A secret value in a variable group is marked with the lock icon; it is then masked in logs and never shown again. The service principal secret is stored only in the service connection.

### Task 3: Create the environment with an approval

1. Select **Pipelines** > **Environments** > **New environment** (or **Create environment**).

2. Enter **lab08-dev** as the **Name**, keep **None** as the resource, and select **Create**.

3. On the environment page, open the **...** menu (upper right corner) and select **Approvals and checks**.

4. Select **+** (or **Approvals**), select **Approvals**, and **Next**. Add your own user as **Approver** and select **Create**.

    > [!NOTE]
    > In Azure DevOps, approvals and checks belong to the protected resource (the environment, a service connection, or a variable group), not to the YAML file. A pipeline cannot remove them by changing its code.

## Exercise 3: Run the pipeline

The exercise consists of the following tasks:

- Task 1: Review the pipeline
- Task 2: Create and run the pipeline
- Task 3: Approve the deployment

### Task 1: Review the pipeline

1. Open **azure-pipelines.yml** in Visual Studio Code and review the following parts:

    - **trigger** runs the pipeline for pushes to **main** that change **infra**, the pipeline file, or the templates. **pr: none** is ignored by Azure Repos; pull requests are validated by a branch policy.
    - **variables** loads the variable group and defines **serviceConnection**, **tfVersion**, and **tfDir**.
    - Stage **Plan**: the step template installs Terraform, and **AzureCLI@2** with **addSpnToEnvironment: true** exposes the service principal to the script, which maps it to the **ARM_\*** variables.
    - **##vso[task.setvariable variable=changes;isOutput=true]** creates an output variable of the step named **tfplan**.
    - Stage **Apply**: a deployment job on **lab08-dev** that runs only when the build is not a pull request and the plan found changes.

    > [!NOTE]
    > The scripts in the pipeline run on the Microsoft-hosted agent, not on your computer, so they do not depend on your shell.

2. Identify the three variable syntaxes in the file:

    - **${{ variables.tfVersion }}**: template expression, resolved when the pipeline is compiled.
    - **$(RESOURCE_GROUP)**: macro, replaced just before a task runs.
    - **dependencies.Plan.outputs['plan.tfplan.changes']** inside **condition**: runtime expression that reads the output of another stage (stage, job, step, variable).

3. Open **pipelines/templates/terraform-install.yml** and note the **version** parameter and the **##vso[task.prependpath]** command that adds Terraform to the PATH.

### Task 2: Create and run the pipeline

1. Select **Pipelines** > **Pipelines** > **New pipeline** (or **Create Pipeline**).

2. Select **Azure Repos Git**, select **devops-lab08**, and select **Existing Azure Pipelines YAML file**. Select the branch **main** and the path **/azure-pipelines.yml**, and select **Continue**.

3. Review the YAML and select **Run**.

4. On the run page, note the message that the pipeline needs permission to access resources before the run can continue. Select **View** and **Permit** for the variable group and the service connection, and confirm with **Permit**.

5. Open the stage **Validate and plan** and the step **Init, validate, and plan**. Verify that the plan adds **5** resources.

    > [!NOTE]
    > The permission prompt appears only for the first run. It is the counterpart of the cleared **Grant access permission to all pipelines** option: each pipeline must be authorized explicitly.

### Task 3: Approve the deployment

1. When the stage **Apply to dev** shows **Waiting**, select **Review** (or **View**), and **Permit** the environment if asked.

2. Select **Approve** after reviewing the plan in the previous stage.

3. Wait for the stage to finish and review the step **Init and apply the saved plan**.

4. Verify the resources. Replace **student01** with the student name. This command is the same in both shells:

    ```bash
    az resource list --resource-group rg-student01-usa --query "[?tags.lab=='08'].{name:name, type:type}" -o table
    ```

5. Select **Pipelines** > **Environments** > **lab08-dev** and note the deployment history with the run number and the commit.

6. In the pipeline list, open the **...** menu of the pipeline, select **Rename/move**, and rename it to **lab08-terraform**.

## Exercise 4: Validate pull requests with a branch policy

The exercise consists of the following tasks:

- Task 1: Create the branch policy
- Task 2: Change the code with a pull request
- Task 3: Complete the pull request and apply

### Task 1: Create the branch policy

1. Select **Repos** > **Branches**. On the **main** branch, open the **...** menu and select **Branch policies**.

2. Turn on **Require a minimum number of reviewers**, set **Minimum number of reviewers** to **1**, and select **Allow requestors to approve their own changes** (a single learner).

3. Under **Build Validation**, select **+** and configure the policy:

    - **Build pipeline**: lab08-terraform
    - **Trigger**: Automatic; **Policy requirement**: Required
    - **Build expiration**: Immediately when main is updated
    - **Display name**: **Terraform plan**

4. Select **Save**. Note that a direct push to **main** is now rejected.

### Task 2: Change the code with a pull request

1. Create a branch:

    ```bash
    git switch -c add-app-subnet
    ```

2. In **infra/variables.tf**, add a third subnet to the default value of **subnets**, and save the file:

    ```hcl
      default = {
        web  = 1
        data = 2
        app  = 3
      }
    ```

3. Commit and push the branch:

    ```bash
    git commit -am "Add app subnet"
    git push -u origin add-app-subnet
    ```

4. In **Repos** > **Files**, select **Create a pull request** in the banner (or **Repos** > **Pull requests** > **New pull request**), with **add-app-subnet** into **main**, and select **Create**.

5. Note the required check **Terraform plan** that starts automatically. Open the run and verify:

    - The stage **Validate and plan** shows **1 to add**, the subnet **this["app"]**.
    - The stage **Apply to dev** is **skipped**, because **Build.Reason** is **PullRequest**.

### Task 3: Complete the pull request and apply

1. When the check succeeds, select **Approve**, then **Complete**. Select **Squash commit**, keep **Delete add-app-subnet after merging**, and select **Complete merge**.

2. Select **Pipelines** and note the new run started by the merge (trigger **Individual CI**). Approve the stage **Apply to dev**.

3. Verify the new subnet. Replace **student01** with the student name. This command is the same in both shells:

    ```bash
    az network vnet subnet list --resource-group rg-student01-usa --vnet-name vnet-student01-lab08 --query "[].{name:name, prefix:addressPrefix}" -o table
    ```

4. Update the local main branch:

    ```bash
    git switch main
    git pull
    ```

## Exercise 5: Destroy the resources

The exercise consists of the following tasks:

- Task 1: Create and run the destroy pipeline
- Task 2: Remove the service connection

### Task 1: Create and run the destroy pipeline

1. Review **azure-pipelines-destroy.yml**: **trigger: none**, a **confirm** runtime parameter with the default **no**, and a stage condition that compares the parameter with **destroy** at compile time.

2. Create a second pipeline from the existing YAML file **/azure-pipelines-destroy.yml** and select **Save** instead of **Run** (open the menu next to **Run**). Rename it to **lab08-destroy**.

3. Select **Run pipeline**, type **destroy** in the parameter box, and select **Run**.

4. Permit the resources if asked, approve the **lab08-dev** environment, and wait for the stage **Destroy** to finish.

5. Verify that no resource with the tag **lab=08** remains. This command is the same in both shells:

    ```bash
    az resource list --resource-group rg-student01-usa --query "[?tags.lab=='08'].name" -o tsv
    ```

### Task 2: Remove the service connection

1. The remaining labs use GitHub. Select **Project settings** > **Service connections** > **sc-azure-lab08**, open the **...** menu, and select **Delete**. The stored client secret is removed with it.

2. Keep the project and the repository as a reference, and keep the state storage account for Lab 09.

## Review

The following table maps the building blocks of this lab to their GitHub counterparts from Lab 07.

| Azure DevOps (Lab 08) | GitHub (Lab 07) |
|---|---|
| Service connection **sc-azure-lab08** | Secrets **AZURE_CLIENT_ID**, **AZURE_CLIENT_SECRET**, ... |
| Variable group **lab08-terraform** | Repository variables |
| Environment **lab08-dev** with an approval | Environment **dev** with required reviewers |
| Build validation branch policy | Ruleset with a required status check |
| Stages, jobs, and a deployment job | Jobs with **needs** and **environment** |
| Step template with parameters | Reusable workflow or composite action |
| Output variable with **isOutput=true** | Step output in **$GITHUB_OUTPUT** |
| Runtime parameter **confirm** | **workflow_dispatch** input **confirm** |
