#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

usage() {
  cat <<'USAGE'
Usage: scripts/trigger-bug.sh [--url <base-url>] [--count <n>]

Sends requests to the store app until it throws, so Azure Monitor sees exceptions.
Requests alternate between GET /stores?q=pizza, which throws, and GET /stores?q=kaffe.

Options:
  --url <base-url>  App base URL. Default: terraform output app_url.
  --count <n>       Number of requests. Default: 10.
  --help            Show this help.

Exit codes:
  0  At least one request failed with HTTP 500.
  1  No request failed.
  2  No app URL, or the app did not become healthy within 2 minutes.
USAGE
}

url=""
count=10

while [[ $# -gt 0 ]]; do
  case "$1" in
    --url)
      url="${2:-}"
      shift 2
      ;;
    --count)
      count="${2:-}"
      shift 2
      ;;
    --help | -h)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if ! [[ "$count" =~ ^[0-9]+$ ]] || [[ "$count" -lt 1 ]]; then
  echo "--count must be a positive integer" >&2
  exit 2
fi

if [[ -z "$url" ]]; then
  url="$(terraform -chdir="$repo_root/infra" output -no-color -json 2>/dev/null | jq -r '.app_url.value // empty' || true)"
fi
if [[ -z "$url" ]]; then
  echo "Pass --url or run scripts/deploy.sh first" >&2
  exit 2
fi
url="${url%/}"

healthy=false
for _ in $(seq 1 24); do
  if [[ "$(curl -s -o /dev/null -m 10 -w '%{http_code}' "$url/healthz" || true)" == "200" ]]; then
    healthy=true
    break
  fi
  sleep 5
done
if [[ "$healthy" != true ]]; then
  echo "App did not become healthy at $url" >&2
  exit 2
fi

failed=0
succeeded=0
for i in $(seq 1 "$count"); do
  if (( i % 2 == 1 )); then
    path="/stores?q=pizza"
  else
    path="/stores?q=kaffe"
  fi
  status="$(curl -s -o /dev/null -m 15 -w '%{http_code}' "$url$path" || true)"
  if [[ "$status" == "500" ]]; then
    failed=$((failed + 1))
  else
    succeeded=$((succeeded + 1))
  fi
done

echo "Sent $count requests to $url: $failed failed (HTTP 500), $succeeded succeeded"
if [[ "$failed" -eq 0 ]]; then
  echo "No exceptions triggered. Is the fix already deployed?"
  exit 1
fi
