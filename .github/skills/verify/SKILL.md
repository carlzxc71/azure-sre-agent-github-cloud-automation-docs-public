---
name: verify
description: Verify a fix on a pull request branch with six checks and post a PASS or FAIL verdict with evidence.
---

# Verify a fix

Run these six checks on the pull request branch. The intended behavior of the filter is in [docs/filter-behavior.md](../../../docs/filter-behavior.md).

## 1. Rerun the repro

1. Install and start the app: `npm ci`, then `npm run dev`.
2. Request the exact URL from the linked issue, for example `curl -i "http://localhost:3000/stores?q=pizza"`.
3. Run `npm run record -- --list` to see every scenario, then record the closest one: `npm run record -- --scenario <closest scenario>`.

The bug must be gone: the response is not HTTP 500. For a search that matches no store, the recording shows the `empty` view.

## 2. Run the project checks

Run `npm test`, `npm run lint` and `npm run typecheck`. All three must be green.

## 3. Check the edge cases around the changed input

Request each input below and compare the result with `docs/filter-behavior.md`.

- no match: `/stores?q=pizza`
- no match in upper case: `/stores?q=PIZZA`
- no match with padding: `/stores?q=%20pizza%20`
- a value over 1,000 characters
- `q` empty: `/stores?q=`
- `q` missing: `/stores`
- whitespace only: `/stores?q=%20%09%20`

The first four must show the empty state. The last three must still show the full list.

## 4. Decide whether the fix addresses the root cause or only the symptom

Check whether the change alters where the bad value comes from or only guards one input. A change that covers only some of the inputs from check 3 is a symptom fix.

## 5. Collect the evidence

Attach the output of `npm test` and the MP4 from `npm run record`. Upload the MP4 to the pull request.

## 6. Post the verdict

Post a comment that starts with `PASS` or `FAIL` and has one line per check, for example `1. Repro: PASS, the response is HTTP 200`. Then add the label `validated` when the verdict is PASS, or `validation-failed` when it is FAIL.
