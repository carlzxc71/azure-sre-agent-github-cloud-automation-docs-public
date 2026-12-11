# SRE Agent setup

Terraform creates the Azure SRE Agent resource, its identities and its role assignments. The script `scripts/configure-sre-agent.sh` then sets up what Terraform cannot: the incident platform, the `incident-reporter` subagent, the response plan, the GitHub connection and the repository. This page describes each part and the values the demo uses.

The Azure SRE Agent bills 4 Azure Agent Units per hour from the moment it exists until you delete it, whether or not it handles an incident. Delete it when you finish.

The SRE Agent resource and its configuration APIs are in preview and may change. The full flow last worked end to end on 2026-12-09, in the private repository this one was copied from. This public copy removes an alert webhook that the run did not depend on, and nobody has deployed the copy in this exact form. If the script fails, configure the agent by hand with the steps at the end of this page.

## The agent resource

`infra/sre-agent.tf` creates the agent with these settings.

- The resource type is `Microsoft.App/agents@2025-05-01-preview`.
- The agent has a system-assigned identity and one user-assigned identity.
- The managed resource group is the demo resource group.
- The action access level is `Low` and the mode is `Review`, so the agent cannot change Azure resources.
- The agent connects to the Application Insights resource of the store app.
- The upgrade channel is `Preview`.
- The monthly Agent Unit limit comes from the variable `sre_agent_monthly_unit_limit`, which accepts 500 to 1,000,000.

The mode `Review` is part of the agent resource's action configuration in `infra/sre-agent.tf`, next to the access level `Low`. The `Autonomous` setting is separate. The script sets it as the `agentMode` of the response plan in step 3 and as the `agentType` of the subagent in step 2. I have not found documentation on how the two settings interact. I treat `Review` and `Low` as the limits on what the agent may do to Azure, and `Autonomous` as the way the plan hands the incident to the subagent.

## Managed identity roles

Terraform creates seven role assignments in `infra/sre-agent.tf`.

| Identity | Role | Scope | Why |
|---|---|---|---|
| User-assigned identity | Reader | Demo resource group | The agent reads the resources it investigates. |
| User-assigned identity | Log Analytics Reader | Demo resource group | The agent runs KQL queries on the Log Analytics workspace. |
| User-assigned identity | Monitoring Reader | Demo resource group | The agent reads alerts and metrics. |
| User-assigned identity | SRE Agent Administrator | The agent resource | As far as I can tell, the agent's own identity needs this role to read and use the agent's configuration. Microsoft's documentation does not say so directly. |
| System-assigned identity | Reader | Demo resource group | Same reason as the Reader role of the user-assigned identity. |
| System-assigned identity | Log Analytics Reader | Demo resource group | Same reason as the Log Analytics Reader role of the user-assigned identity. |
| You, the user who runs Terraform | SRE Agent Administrator | The agent resource | You configure the agent through the script and the portal. |

The reason for the SRE Agent Administrator role on the agent's own identity comes from how the demo behaved, not from documentation. Treat it as my understanding.

No identity gets Contributor or any other write role on the resource group. The only role that is not read-only is SRE Agent Administrator, scoped to the agent resource itself. SRE Agent Administrator is a built-in role with the ID `e79298df-d852-4c6d-84f9-5d13249d1e55`, which is the same in every tenant.

## Incident trigger

The response plan `demo-store-exceptions` starts the agent when an Azure Monitor alert of severity Sev2 fires. The plan uses the Azure Monitor platform, the Autonomous mode and the handler `incident-reporter`, and it is enabled.

Step 3 of `scripts/configure-sre-agent.sh` sends this body to the agent's data plane.

```json
{
  "name": "demo-store-exceptions",
  "type": "IncidentFilter",
  "tags": [],
  "properties": {
    "incidentPlatform": "AzMonitor",
    "priorities": ["Sev2"],
    "agentMode": "Autonomous",
    "handlingAgent": "incident-reporter",
    "isEnabled": true
  }
}
```

If the API answers HTTP 400, the script tries again with the platform name `AzureMonitor`. If the subagent step failed, the script sets the handler to `default` instead.

The alert rule `alert-store-exceptions` has severity 2, which maps to Sev2. The rule needs no action group, because the agent reads fired alerts in its resource group.

## Custom agent instructions

The subagent `incident-reporter` has the type Autonomous. Its instructions come from `infra/sre-agent/response-plan.md`, which reads as follows.

```text
Investigate the exception alert for the store app. Query Application Insights for the exceptions and failed requests in the alert window. Create one GitHub issue in `<owner>/<repo>` with the exception type and message, the stack trace, the KQL query you used, the likely file and line, and the user impact (how many requests failed and when). Add the label `sre-incident`. Do not change any Azure resource. Do not create a second issue if an open issue with the label `sre-incident` already describes this exception.
```

The script replaces `<owner>/<repo>` with the value of `github_repository`. The file `infra/sre-agent/response-plan.md` holds only the custom agent's instructions. The script creates the response plan itself, as the section above shows.

## Tool allow list

Step 2 of the script creates the subagent from this body, which `jq` builds from `infra/sre-agent/response-plan.md`. The script replaces `<owner>/<repo>` in the instructions with the value of `github_repository` before it sends the body.

```json
{
  "name": "incident-reporter",
  "type": "ExtendedAgent",
  "tags": [],
  "properties": {
    "instructions": "Investigate the exception alert for the store app. Query Application Insights for the exceptions and failed requests in the alert window. Create one GitHub issue in `<owner>/<repo>` with the exception type and message, the stack trace, the KQL query you used, the likely file and line, and the user impact (how many requests failed and when). Add the label `sre-incident`. Do not change any Azure resource. Do not create a second issue if an open issue with the label `sre-incident` already describes this exception.",
    "handoffDescription": "Investigates store-app exception alerts and opens a GitHub issue labeled sre-incident.",
    "tools": [
      "RunAzCliReadCommands",
      "QueryAppInsightsUsingAppId",
      "QueryLogAnalyticsByWorkspaceId"
    ],
    "agentType": "Autonomous"
  }
}
```

The `tools` list is the tool allow list. It holds three tools.

- `RunAzCliReadCommands` lets the agent run read-only Azure CLI commands.
- `QueryAppInsightsUsingAppId` lets the agent run queries on the Application Insights resource.
- `QueryLogAnalyticsByWorkspaceId` lets the agent run KQL queries on the Log Analytics workspace.

The script adds no GitHub tools to the subagent. Steps 4 and 5 connect GitHub to the agent itself, with the token and the repository. In the run on 2026-12-09 the agent created the issue. If yours cannot, add the GitHub tools to the subagent in the portal.

## GitHub connector

Step 4 of the script adds a personal access token connector for `github.com`. Step 5 adds the repository entry for your private copy. The token needs Contents read and Issues read and write on that repository only, as `docs/deploy.md` describes.

## Least privilege

- Every Azure role except SRE Agent Administrator is a read-only role scoped to one resource group.
- The agent runs with `Low` access in `Review` mode.
- The GitHub token covers one repository, with Contents read and Issues read and write only.
- The token has a short expiry.
- The variable `sre_agent_monthly_unit_limit` sets the agent's monthly Agent Unit limit. I have not tested what happens when the agent reaches it. Deleting the agent is the only sure way to stop the cost.
- The repository is private, so strangers cannot put text into the issues the agent reads.

## Configure the agent in the portal

Use these steps when the script fails or when the preview API has changed. Portal labels may differ from the names below, because the product is in preview and may change.

### SRE Agent step 1: incident platform

Open the agent in the Azure portal, then open Settings and Incident platform. Choose Azure Monitor. Check that it shows as connected.

### SRE Agent step 2: subagent

Open Builder, then Subagents, then New. Name the subagent `incident-reporter`. Paste the instructions from `infra/sre-agent/response-plan.md` with your repository in place of `<owner>/<repo>`. Add the three tools from the tool allow list and set the type to Autonomous. After you finish steps 4 and 5, test it in a chat by asking it to create and close a test issue. If it cannot, add the GitHub tools to the subagent, as the tool allow list section describes.

### SRE Agent step 3: response plan

Open Incidents, then Triggers and response plans, and create a plan named `demo-store-exceptions`. Choose Azure Monitor as the platform, Sev2 as the priority and Autonomous as the mode. Set the handler to `incident-reporter` and enable the plan.

### SRE Agent step 4: GitHub connection

Open Settings, then Connectors, and choose GitHub. Choose the personal access token option and paste your token.

### SRE Agent step 5: repository

Open Settings, then Repositories, and choose Add. Enter `https://github.com/<owner>/<repo>` with your private copy.
