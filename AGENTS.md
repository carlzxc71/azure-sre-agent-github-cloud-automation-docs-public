# Agent instructions

This repository is a demo. A small Express store app written in TypeScript runs in Azure, the Azure SRE Agent opens a GitHub issue when the app throws, and three GitHub Copilot automations reproduce, fix and validate the bug.

## When someone asks you to set up the demo

Guide the person through [docs/deploy.md](docs/deploy.md) from top to bottom. Work on one section at a time, and confirm that it worked before you start the next.

- Start by checking that the tools in "Tools to install" are present, for example with `az version`, `terraform version`, `node --version`, `jq --version` and `gh auth status`.
- The flow must run in the person's own private copy of this repository. Do not set it up in a public repository or a fork.
- Before you run `scripts/deploy.sh`, tell the person that the Azure SRE Agent bills 4 Azure Agent Units per hour until they delete it, and wait for their go-ahead. Do not pass `--yes`. Let them read and approve the Terraform plan.
- Do not ask for the GitHub token in the chat, and do not write it to a file. The person runs the `read -rs` command from the guide in their own terminal, and then runs `scripts/configure-sre-agent.sh` in that same terminal.
- The person does some steps themselves: `az login`, the GitHub token, and the three automations in the repository's Agents tab. For each automation, show them the settings table and the prompt from the matching file in `automations/`, and follow [docs/automations.md](docs/automations.md).
- Run `scripts/trigger-bug.sh` only after the agent is configured and the labels and all three automations exist. An alert that fires early blocks the next one until it resolves.
- When a script fails, read its output and the matching section of [docs/sre-agent.md](docs/sre-agent.md) before you retry.
- When the person finishes, remind them of the "Tear down" section, because the SRE Agent costs money until it is deleted.

## Layout

- `src/` holds the app. `app.ts` builds the Express app, `server.ts` starts it, `telemetry.ts` turns on Azure Monitor, `stores/` holds the store data and the filter, and `views/` renders the HTML pages.
- `tests/` holds the Vitest tests for the app.
- `scripts/` holds the record command and the scripts that deploy the demo, configure the SRE Agent and trigger the bug.
- `infra/` holds the Terraform for the Azure resources.
- `automations/` holds the prompts for the GitHub automations.
- `docs/` holds the guides for deploying the demo, the SRE Agent and the automations, and the intended filter behavior.

## Commands

- `npm ci` installs dependencies.
- `npm run dev` starts the app on port 3000 with reload.
- `npm test` runs the app tests.
- `npm run lint` runs ESLint and ShellCheck.
- `npm run typecheck` runs the TypeScript compiler without output.
- `npm run record -- --scenario <name>` records an MP4 of a browser scenario into `recordings/`.
- `npm run record -- --list` lists the scenario names.

## Adding a test

- To add a filter case, add one row to the `it.each` table in `tests/filter.test.ts`.
- To add an HTTP case, add one `it` block to `tests/app.test.ts`.

## Page markers

Tests and recordings rely on these markers and nothing else.

- Every page has exactly one `<main data-view="...">`. The values are `list`, `error` and one for a filter with no matches, which `src/views/storeList.ts` sets.
- In the `list` view, each store is an element with `data-store-id="<id>"` that holds the name and city.
- The filter form is `<form method="get" action="/stores">` with `<input name="q" id="q">` and `<button type="submit" id="filter-submit">`. The input keeps the submitted value.
- In the `error` view, an `<h1>` shows `Something went wrong` and an element with `data-ref` holds the reference id. The error view has no `data-store-id` elements.
