# Deploy the demo and run the flow

This guide takes you from a private copy of the repository to a full run of the flow and then to teardown. Plan for about an hour, plus the time the agents need to work.

Run the flow only in your own private copy of this repository. On a public repository anyone can open an issue, and the text of that issue reaches the agents. Do not fork this repository for the flow.

## Tools to install

| Tool | Why |
|---|---|
| Azure CLI | Sign in and deploy. |
| Terraform 1.5 or later | Creates the Azure resources. CI uses 1.14. |
| Node.js 22 | Builds and tests the app. The version is in `.nvmrc`. |
| jq, zip and curl | The scripts use them. |
| GitHub CLI `gh` | Creates the private copy and the labels. |
| bash | Runs the scripts. |
| git | Clones the repository and reverts the fix. |
| ShellCheck | Needed only for `npm run lint`. |

Run `gh auth login` once so that `gh` can create the private copy and the labels.

You also need an Azure account with the permissions and a GitHub Copilot plan with the features that the README lists under [Before you start](../README.md#before-you-start).

The scripts run on macOS and Linux, and on Windows through WSL.

## Make a private copy

Create an empty private repository, then push this repository's `main` branch to it.

```bash
gh repo create <you>/<name> --private
git clone https://github.com/carlzxc71/azure-sre-agent-github-cloud-automation-docs-public.git
cd azure-sre-agent-github-cloud-automation-docs-public
git remote set-url origin https://github.com/<you>/<name>.git
git push -u origin main
```

The copy must be private because the text of every issue reaches the agents.

## Sign in to Azure

```bash
az login
az account set --subscription <subscription-id>
az account show
```

Your subscription may have an Allowed locations policy that blocks Sweden Central, or the SRE Agent may not be offered there. In that case set `location` in `infra/terraform.tfvars` to an allowed region where the SRE Agent is available.

## Fill in the Terraform variables

Copy `infra/terraform.tfvars.example` to `infra/terraform.tfvars` and set `github_repository` to your private copy as `owner/name`. Git ignores this file.

The variable `sre_agent_enabled` turns the SRE Agent on or off. The variable `sre_agent_monthly_unit_limit` sets the agent's monthly Agent Unit limit and accepts 500 to 1,000,000. I have not tested what happens when the agent reaches the limit. Deleting the agent is the only sure way to stop the cost.

## Deploy

```bash
scripts/deploy.sh
```

The Azure SRE Agent bills 4 Azure Agent Units per hour from the moment it exists until you delete it, whether or not it handles an incident. See [Tear down](#tear-down) for how to delete it.

Terraform shows the plan and asks you to approve it. The option `--yes` skips the prompt. The script then builds the app, deploys it as a zip file and waits until `/healthz` answers.

Terraform creates the resource group, the App Service plan and web app, the Log Analytics workspace, Application Insights, the alert rule, and the SRE Agent with its user-assigned identity and role assignments.

Check the app. The first command prints `ok`. The second returns HTTP 200 with a page that lists two stores, Hamnens Kaffe and then Norrsken Kaffe, because both names contain "kaffe".

```bash
curl "$(terraform -chdir=infra output -raw app_url)/healthz"
curl -i "$(terraform -chdir=infra output -raw app_url)/stores?q=kaffe"
```

Do not send `/stores?q=pizza` yet. No store matches "pizza", so the request returns HTTP 500 and fires the alert. The first no-match request belongs in [Trigger the bug](#trigger-the-bug). The alert rule keeps state, so an alert that fires early blocks a later one until it resolves. The agent is not configured yet, and the labels and the automations do not exist yet.

## Create a GitHub token for the SRE Agent

Create a fine-grained personal access token that covers only your private copy. In GitHub, open Settings, then Developer settings, then Personal access tokens, then Fine-grained tokens. Give the token Contents read and Issues read and write on that repository, and set a short expiry. Keep it in your shell and nowhere else.

Read the token into an environment variable. The first command shows no prompt. Paste the token and press Enter. The `-s` option keeps the token off the screen, and the token stays out of your shell history.

```bash
read -rs SRE_AGENT_GITHUB_PAT
export SRE_AGENT_GITHUB_PAT
```

## Configure the SRE Agent

```bash
scripts/configure-sre-agent.sh
```

The script prints `ok` for each of five steps. If a step fails, follow the section of the same name in [sre-agent.md](sre-agent.md#configure-the-agent-in-the-portal).

The SRE Agent resource and its configuration APIs are in preview and may change. The full flow last worked end to end on 2026-12-09, in the private repository this one was copied from. This public copy removes an alert webhook that the run did not depend on, and nobody has deployed the copy in this exact form.

## Create the labels

The automations trigger on labels, so the labels must exist first. Run the commands in the folder of your private copy, so that `gh` uses the right repository.

```bash
gh label create sre-incident --color d73a4a --description "Incident opened from Azure Monitor"
gh label create bug-reproduced --color fbca04 --description "Reproducer confirmed the bug with a failing test"
gh label create needs-validation --color 1d76db --description "Fix ready for the Validator"
gh label create validated --color 0e8a16 --description "Validator verdict PASS"
gh label create validation-failed --color b60205 --description "Validator verdict FAIL"
gh label list
```

## Create the three automations

Follow [automations.md](automations.md) and create all three automations before you trigger the bug.

## Trigger the bug

```bash
scripts/trigger-bug.sh
```

The script sends ten requests, alternating between a search for `pizza`, which fails, and a search for `kaffe`, which works. It prints how many requests failed with HTTP 500, and it exits with code 0 when at least one failed. This is the first no-match request. Run it only after you have configured the agent and created the labels and the automations.

## Follow the chain

Watch these steps in order. The waits are rough.

1. The exception appears in Application Insights within a few minutes.
2. The alert fires in Azure Monitor under Alerts. The rule evaluates every minute over a five-minute window.
3. The SRE Agent starts a run, which you see in the agent's portal under Incidents.
4. The agent opens an issue in your repository with the label `sre-incident`.
5. The Reproducer comments with a failing test and a video, and adds `bug-reproduced`.
6. The Fixer opens a pull request with the label `needs-validation`.
7. The Validator comments with a PASS verdict and a video, and adds `validated`.

## Review and merge

Read the diff and the Validator's comment. CI on pull requests from the Copilot agent waits for approval. Open the pull request and choose "Approve and run workflows". Merge when CI is green.

The flow stops at a pull request. No agent merges, so you review the change and merge it yourself.

Merging does not deploy anything. The repository has no deploy workflow, so the Azure app keeps returning HTTP 500 for a search with no match until you run `git pull` and then `scripts/deploy.sh --code-only`.

## If no issue appears

Check these in order.

1. The alert fired. In Azure Monitor under Alerts, look for the rule `alert-store-exceptions`. The rule needs no action group, because the agent reads fired alerts in its resource group.
2. The alert was not already in the Fired state when you triggered the bug. The rule keeps state, so a new exception raises no new alert until the earlier one shows Resolved. Wait for Resolved, then trigger again.
3. No open issue with the label `sre-incident` exists from an earlier run. The agent's instructions tell it not to open a second issue for the same exception. Close the old issue, wait for the alert to resolve, and trigger again.
4. The response plan `demo-store-exceptions` is enabled and the incident platform shows Azure Monitor.
5. The agent's run history under Incidents shows a run for the alert.
6. The GitHub connector shows as connected and your repository is in the list.
7. The subagent `incident-reporter` exists.

If the Validator fails the fix, read [the retry section](automations.md#when-the-validator-fails-a-fix).

## Run it again

Wait until the alert shows Resolved. That takes at least 20 minutes after the last trigger, because the rule keeps state and resolves itself automatically.

Close the earlier issue and pull request if they are still open.

If you merged the fix, bring the bug back by reverting it. Pull first, so that the revert starts from the merged code.

```bash
git pull
git revert -m 1 <merge commit>
git push
```

The form above is for a merge commit. If you squash merged the pull request, the fix is a single ordinary commit, so use this instead. Pull first here too.

```bash
git pull
git revert <commit>
git push
```

Pushing the revert does not change Azure. Deploy it with the code-only option, then trigger the bug again.

```bash
scripts/deploy.sh --code-only
```

## Tear down

The Azure SRE Agent bills 4 Azure Agent Units per hour from the moment it exists until you delete it, whether or not it handles an incident. Delete it when you finish.

```bash
terraform -chdir=infra destroy
```

Check that the resources are gone. The first command prints `false`. The second fails or prints an empty list.

```bash
az group exists --name rg-sre-agent-demo
az resource list --resource-group rg-sre-agent-demo
```

In GitHub, delete the three automations, the five labels, any open demo pull requests and the token.

To pause between sessions instead, set `sre_agent_enabled = false` in `infra/terraform.tfvars` and run `scripts/deploy.sh --infra-only`. After you turn it back on, run `scripts/configure-sre-agent.sh` again.
