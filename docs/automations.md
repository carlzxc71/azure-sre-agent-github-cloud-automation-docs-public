# Copilot automations

Three automations hand work to each other by label. They run as Copilot cloud agents in your repository. The flow needs a Copilot plan that includes automations. The video, recorded on 2026-12-09, named Copilot Pro, Pro+, Max, Business and Enterprise. Plans change, so check GitHub's documentation for the current list.

Every automation run spends AI credits from the account of the person who created the automation. The limits in each automation file cap the spend per run and per day. In a private repository, CI runs and Copilot agent sessions also use GitHub Actions minutes. As I understand it, GitHub bills both the AI credits and the Actions minutes to the person who created the automation.

## The label chain

```text
issue  [sre-incident]      -> Reproducer
issue  [bug-reproduced]    -> Fixer       -> pull request [needs-validation]
pull request [needs-validation] -> Validator -> [validated] or [validation-failed]
```

Each automation adds the next label and never adds a label that belongs to a later step. The flow stops at a pull request. No agent merges, so you review the change and merge it yourself.

## Create an automation

Create each automation in your repository's Agents tab, under Automations.

1. Open the Agents tab, then Automations, and choose to create an automation.
2. Choose "Create manually".
3. Name the automation, for example Reproducer, Fixer or Validator.
4. Pick the trigger and the label.
5. Under More options, tick "Include activity from Copilot in the cloud, including automations". Without it, an automation does not see the labels that the previous automation added.
6. Paste the prompt from the file exactly.
7. Pick the tools the file lists.
8. Set the credit limit per run and the daily credit limit.
9. Pick the model.

Then compare the result with the "Checks after creating it" list at the end of the same file.

## The three automations

| Automation | Trigger | Tools | Not allowed | Per run | Per day | Model | File |
|---|---|---|---|---|---|---|---|
| Reproducer | Issue labeled `sre-incident` | Comment on issue, upload image or video attachments, update issue labels | Push | 30 | 200 | Claude Sonnet | [reproducer.md](../automations/reproducer.md) |
| Fixer | Issue labeled `bug-reproduced` | Push to branch, create pull request, update labels | Merge | 60 | 300 | Claude Sonnet | [fixer.md](../automations/fixer.md) |
| Validator | Pull request labeled `needs-validation` | Comment on pull request, upload image or video attachments, update labels | Push, merge, close pull request | 40 | 200 | A GPT model, from a different vendor than the Fixer's | [validator.md](../automations/validator.md) |

The limits count AI credits. Each file holds the prompt, and you must paste it exactly. The video ran all three automations on the same model. This repository suggests a different model family for the Validator, so that a second model checks the work of the first.

## AI credits and limits

Every run spends AI credits from the account of the person who created the automation. A run stops when it reaches its per-run limit, and the automation stops starting runs when it reaches its daily limit.

If a run stops early, read its log. Raise the limit in the automation's settings if the task needs more. Then start the run again by removing the trigger label and adding it again.

## When the Validator fails a fix

The Fixer's trigger is the issue label `bug-reproduced`, which does not fire again after `validation-failed`. You have two ways to continue.

1. Remove `bug-reproduced` from the issue and add it again. The Fixer starts a second attempt. The Fixer's prompt tells it to push to the existing pull request branch when that pull request carries `validation-failed`.
2. Push a fix to the pull request branch yourself. Then remove `validation-failed` from the pull request and add `needs-validation`, which starts the Validator again.

## Why the Validator runs the tests itself

CI on pull requests from the Copilot agent waits for approval. The Validator's prompt therefore tells it to run `npm test`, lint and typecheck itself. It follows [.github/skills/verify/SKILL.md](../.github/skills/verify/SKILL.md).

## Copilot setup steps

The workflow [.github/workflows/copilot-setup-steps.yml](../.github/workflows/copilot-setup-steps.yml) installs the Node dependencies, Playwright Chromium and ffmpeg, so the Reproducer and the Validator can record video. The file [.github/copilot-instructions.md](../.github/copilot-instructions.md) tells the agents the layout and the commands of the repository.
