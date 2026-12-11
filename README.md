# Azure SRE Agent and GitHub Copilot automations demo

This repository goes with the YouTube video "Azure SRE Agent + GitHub Cloud Automations = Self-Healing Apps?". A small store app throws an exception in Azure, the Azure SRE Agent opens a GitHub issue, and three Copilot automations reproduce, fix and validate the bug. A human reviews and merges the fix.

## Set it up with a coding agent

You do not have to read the guides yourself. Make a private copy of this repository, clone it, open it in a coding agent such as Claude Code, GitHub Copilot or Codex, and give the agent this prompt.

```text
Read AGENTS.md and docs/deploy.md, then guide me through setting up this demo one step at a time.
```

[AGENTS.md](AGENTS.md) tells the agent to follow the deploy guide in order and to warn you about the cost before it creates anything in Azure. You still do three things yourself: sign in to Azure, create the GitHub token, and create the three automations in GitHub.

## What the video promised and where to find it

| Item | Where |
|---|---|
| Managed identity roles and why each is needed | [docs/sre-agent.md](docs/sre-agent.md#managed-identity-roles) |
| SRE Agent configuration | [Incident trigger](docs/sre-agent.md#incident-trigger), [custom agent instructions](docs/sre-agent.md#custom-agent-instructions), [tool allow list](docs/sre-agent.md#tool-allow-list) |
| The three automation prompts | [automations/reproducer.md](automations/reproducer.md), [automations/fixer.md](automations/fixer.md) and [automations/validator.md](automations/validator.md) |
| How to create the automations | [docs/automations.md](docs/automations.md) |

Each file in `automations/` holds the settings for one automation and the prompt to paste into GitHub.

## The flow

```text
scripts/trigger-bug.sh
  -> GET /stores?q=pizza returns HTTP 500
  -> Application Insights records the exception
  -> Azure Monitor alert fires (Sev2)
  -> SRE Agent queries the logs, reads the code, opens an issue   [sre-incident]
  -> Reproducer: failing test and video                            [bug-reproduced]
  -> Fixer: pull request with the fix                              [needs-validation]
  -> Validator: checks the fix, video, PASS comment                [validated]
  -> you review and merge
```

1. `scripts/trigger-bug.sh` sends a search for `pizza`, and the store app answers with HTTP 500.
2. Application Insights records the exception.
3. An Azure Monitor alert of severity Sev2 fires.
4. The SRE Agent queries the logs, reads the code and opens a GitHub issue with the label `sre-incident`.
5. The Reproducer adds a failing test and a video, then adds the label `bug-reproduced`.
6. The Fixer opens a pull request with the fix and the label `needs-validation`.
7. The Validator checks the fix, uploads a video, comments PASS and adds the label `validated`.
8. You review the pull request and merge it.

## What is in this repository

| Path | What it holds |
|---|---|
| `src/` | The Express store app, with the planted bug. |
| `tests/` | Vitest tests. |
| `infra/` | Terraform for the app, the monitoring and the SRE Agent, and `infra/sre-agent/response-plan.md`. |
| `scripts/` | The deploy, configure, trigger and record scripts. |
| `automations/` | The settings and the prompt for each automation. |
| `AGENTS.md` | Instructions for coding agents: how to guide you through the setup, and the layout and commands that the automations rely on. |
| `.github/` | CI and the Copilot setup steps. |
| `docs/` | The three guides and the intended filter behavior. |

## Before you start

- You need an Azure subscription where you can create resource groups and role assignments.
- You need a region where the SRE Agent is available. The default is Sweden Central.
- You need a GitHub account with a Copilot plan that includes automations. The video, recorded on 2026-12-09, named Copilot Pro, Pro+, Max, Business and Enterprise. Plans change, so check GitHub's documentation for the current list.
- You need the tools listed in [docs/deploy.md](docs/deploy.md#tools-to-install).

Run the flow only in your own private copy of this repository. On a public repository anyone can open an issue, and the text of that issue reaches the agents. Do not fork this repository for the flow.

## Cost

The Azure SRE Agent bills 4 Azure Agent Units per hour from the moment it exists until you delete it, whether or not it handles an incident. Delete it when you finish.

Every automation run spends AI credits from the account of the person who created the automation. The limits in each automation file cap the spend per run and per day. In a private repository, CI runs and Copilot agent sessions also use GitHub Actions minutes. As I understand it, GitHub bills both the AI credits and the Actions minutes to the person who created the automation.

The web app is public. Anyone who has its URL can send a search that matches no store, which fires the alert and starts an SRE Agent run and the three automations at your cost. The URL has a random suffix, and the credit limits cap what one day can cost. Do not share the URL, and tear the demo down when you finish.

The App Service plan and the Log Analytics workspace also create charges while they exist. To remove everything, run the command below, and read the [tear down section](docs/deploy.md#tear-down) of the deploy guide.

```bash
terraform -chdir=infra destroy
```

## Things to know

The SRE Agent resource and its configuration APIs are in preview and may change. The full flow last worked end to end on 2026-12-09. The repository has changed since that run, and nobody has deployed it in its current form. If `scripts/configure-sre-agent.sh` fails, configure the agent by hand with [docs/sre-agent.md](docs/sre-agent.md#configure-the-agent-in-the-portal).

The flow stops at a pull request. No agent merges. You review the change and merge it yourself. Merging does not deploy anything. This repository has no deploy workflow, so the Azure app keeps returning HTTP 500 for a search with no match until you run `git pull` and `scripts/deploy.sh --code-only`.

## Guides

- [docs/deploy.md](docs/deploy.md) takes you from a private copy to a full run and then to teardown.
- [docs/sre-agent.md](docs/sre-agent.md) covers the roles, the trigger, the instructions, the tools and the GitHub connector.
- [docs/automations.md](docs/automations.md) explains how to create the three automations and how the label chain works.

## Commands

| Command | What it does |
|---|---|
| `npm ci` | Installs the dependencies. |
| `npm run dev` | Starts the app on port 3000 with reload. |
| `npm run build` | Compiles the app to `dist/`. |
| `npm start` | Runs the compiled app. |
| `npm test` | Runs the Vitest tests. |
| `npm run lint` | Runs ESLint and ShellCheck. |
| `npm run typecheck` | Runs the TypeScript compiler without output. |
| `npm run record -- --scenario <name>` | Records an MP4 of a browser scenario. |
| `npm run record -- --list` | Lists the scenario names. |
| `scripts/deploy.sh` | Creates the Azure resources and deploys the app. |
| `scripts/configure-sre-agent.sh` | Configures the SRE Agent. |
| `scripts/trigger-bug.sh` | Sends requests that make the app throw. |

Each script prints its options with `--help`.

## Use this with your own application

The SRE Agent sees only what reaches Application Insights or a Log Analytics workspace. Your app must send its logs and exceptions there.

No alert exists until you write one. [infra/monitoring.tf](infra/monitoring.tf) shows one log alert to start from. The priority of the response plan must match the severity of the alert.

You must know what can break in your app, because the agents work from the alert and the code.

| File | What to change |
|---|---|
| [infra/monitoring.tf](infra/monitoring.tf) | The alert query and severity. |
| [infra/sre-agent.tf](infra/sre-agent.tf) | The managed resource groups and the role scopes. |
| [infra/sre-agent/response-plan.md](infra/sre-agent/response-plan.md) | The app name, the investigation steps and the repository. |
| [automations/reproducer.md](automations/reproducer.md) | `npm run dev`, the record command and the test layout. |
| [automations/fixer.md](automations/fixer.md) | The test and lint commands. |
| [automations/validator.md](automations/validator.md) | The checks for your app. |
| [AGENTS.md](AGENTS.md) | Your layout and commands. |
| [.github/workflows/copilot-setup-steps.yml](.github/workflows/copilot-setup-steps.yml) | What the agents need installed. |

The automation prompts and `AGENTS.md` name parts of this demo: `npm run dev`, `npm run record`, `npm test`, `npm run lint`, `tests/filter.test.ts` and the scenario names. Replace them with the equivalents in your app.

## License

MIT. See [LICENSE](LICENSE).
