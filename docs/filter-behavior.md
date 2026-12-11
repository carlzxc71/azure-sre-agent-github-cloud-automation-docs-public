# Filter behavior

This page describes how `GET /stores?q=<value>` should behave.

## Rule

- If the value is empty, missing or only whitespace after trimming, there is no filter. The page shows the full list of stores.
- Otherwise, trim the value and match it against store names without regard to letter case. A store matches when its name contains the trimmed value.
- If no store matches, the page shows the empty state.
- Any value is safe to send, including values over 1,000 characters. The page always renders.

## Cases

| Case | Example request | Result |
|---|---|---|
| Valid | `/stores?q=kaffe` | Stores whose name contains `kaffe`, ignoring case |
| Padded | `/stores?q=%20kaffe%20` | Same as `kaffe` |
| No match | `/stores?q=pizza` | Empty state |
| Empty | `/stores?q=` | Full list |
| Missing | `/stores` | Full list |
| Whitespace-only | `/stores?q=%20%20%09` | Full list |
| Very long | `q` of 1,001 or more characters | A response, either the empty state or a list |
| Repeated | `/stores?q=a&q=b` | Full list, because only a single value counts |
