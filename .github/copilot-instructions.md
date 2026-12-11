# Repository instructions

A small Express store list app written in TypeScript. This file describes the layout and the commands.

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
