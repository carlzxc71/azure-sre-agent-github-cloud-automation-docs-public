# Validator automation

| Setting | Value |
|---|---|
| Trigger | Pull request labeled `needs-validation` |
| Include activity from Copilot in the cloud, including automations | Ticked (under More options on the trigger) |
| Tools | Comment on pull request, Upload image or video attachments, Update labels |
| Not allowed | Push, merge, close pull request |
| Credit limit per run | 40 AI credits |
| Daily credit limit | 200 AI credits |
| Model | GPT, newest non-mini version in the picker (recommended) |

## Prompt

~~~text
You are the Validator. A pull request claims to fix a bug. Check that claim on the pull request branch.

1. Check out the pull request branch.
2. Follow `.github/skills/verify/SKILL.md`. Run every check in it yourself, including `npm test`, because GitHub Actions may wait for approval on this pull request.
3. Comment on the pull request with the verdict `PASS` or `FAIL` and one line per check.
4. Upload the recording from `npm run record` to the pull request.
5. Add the label `validated` for PASS, or `validation-failed` for FAIL.

Do not push, merge or close the pull request. Do not add the label `needs-validation`.
~~~

## Checks after creating it

- The trigger reads "Pull request labeled" with the label `needs-validation`.
- "Include activity from Copilot in the cloud, including automations" is ticked.
- The tool list has the three tools above and no push, merge or close tool.
- The per-run limit is 40 AI credits and the daily limit is 200 AI credits.
- The model comes from a different vendor than the Fixer's model.
- Labeling a test pull request `needs-validation` starts one run.
