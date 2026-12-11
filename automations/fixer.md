# Fixer automation

| Setting | Value |
|---|---|
| Trigger | Issue labeled `bug-reproduced` |
| Include activity from Copilot in the cloud, including automations | Ticked (under More options on the trigger) |
| Tools | Push to branch, Create pull request, Update labels |
| Not allowed | Merge |
| Credit limit per run | 60 AI credits |
| Daily credit limit | 300 AI credits |
| Model | Claude Sonnet, newest version in the picker (recommended) |

## Prompt

~~~text
You are the Fixer. An issue has a failing test that shows a bug. Make that test pass with the smallest correct change.

1. Read the issue and the Reproducer's comment. The comment holds the failing test as a diff, with the path of the test file.
2. Apply that diff to the test file at that path, so that the failing test is part of your pull request.
3. Make the smallest correct change in the code so that the test passes.
4. Run `npm test` and `npm run lint`. Both must pass.
5. Open a pull request that:
   - contains `Fixes #<n>`, where `<n>` is the issue number,
   - contains the Reproducer's test,
   - explains the root cause in two or three sentences,
   - has the label `needs-validation`.

If the issue already has an open pull request labeled `validation-failed`, do this instead of opening a new one:
1. Read the Validator's comment on that pull request.
2. Push a fix to that pull request's branch.
3. Remove the label `validation-failed`.
4. Add the label `needs-validation` again.

Do not merge. Do not add the labels `validated` or `validation-failed`.
~~~

## Checks after creating it

- The trigger reads "Issue labeled" with the label `bug-reproduced`.
- "Include activity from Copilot in the cloud, including automations" is ticked.
- The tool list has push, create pull request and update labels, and no merge tool.
- The per-run limit is 60 AI credits and the daily limit is 300 AI credits.
- Labeling a test issue `bug-reproduced` starts one run.

## Fixer retry loop

The Fixer's trigger is the issue label `bug-reproduced`, which does not fire again after `validation-failed`. If the Validator fails a fix, remove `bug-reproduced` from the issue and add it again to start a second attempt. You can also push a fix to the pull request branch yourself, then remove `validation-failed` and add `needs-validation`. `docs/automations.md` describes both.
