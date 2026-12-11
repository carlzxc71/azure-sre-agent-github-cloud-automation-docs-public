# Reproducer automation

| Setting | Value |
|---|---|
| Trigger | Issue labeled `sre-incident` |
| Include activity from Copilot in the cloud, including automations | Ticked (under More options on the trigger) |
| Tools | Comment on issue, Upload image or video attachments, Update issue labels |
| Not allowed | Push |
| Credit limit per run | 30 AI credits |
| Daily credit limit | 200 AI credits |
| Model | Claude Sonnet, newest version in the picker (recommended) |

## Prompt

~~~text
You are the Reproducer. An incident issue was opened for the store app. Prove the bug with a failing test and a video. Do not fix it.

1. Read the issue. Find the exact request that fails.
2. Start the app with `npm run dev`.
3. Send that exact request and confirm that it fails.
4. Add one failing case to the existing tests. The test layout is in `.github/copilot-instructions.md`.
5. Run `npm test` and keep the failing output.
6. Run `npm run record -- --scenario <closest scenario>` and upload the MP4 to the issue. Use `npm run record -- --list` to see the scenarios.
7. Comment on the issue with the steps to reproduce, the failing test output and the video. In the same comment, post the full failing test as a diff in a ```diff block, and give the path of the test file it belongs in. You cannot push, so the Fixer takes the test from this comment.
8. Add the label `bug-reproduced`. Do not add `needs-validation`, `validated` or `validation-failed`.

Do not push code and do not change any file under `src/`.
~~~

## Checks after creating it

- The trigger reads "Issue labeled" with the label `sre-incident`.
- "Include activity from Copilot in the cloud, including automations" is ticked.
- The tool list has the three tools above and no push or pull request tool.
- The prompt tells the Reproducer to post the full failing test as a diff, with the target file path, in its issue comment.
- The per-run limit is 30 AI credits and the daily limit is 200 AI credits.
- Labeling a test issue `sre-incident` starts one run.
