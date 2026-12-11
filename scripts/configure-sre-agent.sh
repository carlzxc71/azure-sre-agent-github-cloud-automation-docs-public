#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
infra_dir="$repo_root/infra"
api_version="2025-05-01-preview"

usage() {
  cat <<'USAGE'
Usage: SRE_AGENT_GITHUB_PAT=<token> scripts/configure-sre-agent.sh [--skip-github]

Configures the deployed Azure SRE Agent through its preview APIs. Each step
prints "ok <step>" or "FAILED <step>: <HTTP status> <first line of response>".
You can do a failed step by hand in the portal. docs/sre-agent.md describes each step.

Options:
  --skip-github  Skip the GitHub connection and the repository.
  --help         Show this help.

Environment:
  SRE_AGENT_GITHUB_PAT  Token with Contents read and Issues read and write on the
                        demo repository. Without it the GitHub steps are skipped.

Exit codes:
  0  Every attempted step succeeded.
  1  At least one step failed.
  2  The SRE Agent is not deployed.
USAGE
}

skip_github=false

while [[ $# -gt 0 ]]; do
  case "$1" in
    --skip-github)
      skip_github=true
      shift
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

tf_output() {
  local value
  value="$(terraform -chdir="$infra_dir" output -no-color -json 2>/dev/null | jq -r --arg name "$1" '.[$name].value // empty')" || return 1
  [[ -n "$value" ]] || return 1
  printf '%s' "$value"
}

not_deployed() {
  echo "SRE Agent is not deployed; run scripts/deploy.sh first" >&2
  exit 2
}

resource_group="$(tf_output resource_group_name)" || not_deployed
agent_name="$(tf_output sre_agent_name)" || not_deployed
endpoint="$(tf_output sre_agent_endpoint)" || not_deployed
repository="$(tf_output github_repository)" || not_deployed
endpoint="${endpoint%/}"
repo_name="${repository##*/}"

step_names=(
  ""
  "SRE Agent step 1: incident platform"
  "SRE Agent step 2: subagent"
  "SRE Agent step 3: response plan"
  "SRE Agent step 4: GitHub connection"
  "SRE Agent step 5: repository"
)
failed=()
skipped=()
last_status=""
last_body=""

ok() {
  echo "ok ${step_names[$1]}"
}

fail() {
  local first_line
  first_line="$(head -n 1 <<<"$last_body")"
  echo "FAILED ${step_names[$1]}: $last_status $first_line"
  failed+=("$1")
}

subscription_id="$(az account show --query id -o tsv)"
arm_base="https://management.azure.com/subscriptions/$subscription_id/resourceGroups/$resource_group/providers/Microsoft.App/agents/$agent_name"

# Sends the JSON body in $2 to the data plane with a fresh token. curl reads
# the token header and the body from pipes, so neither one shows up in the
# process list or in a temporary file.
data_plane_put() {
  local path="$1" body="$2" token out
  if ! token="$(az account get-access-token --resource https://azuresre.dev --query accessToken -o tsv 2>&1)"; then
    last_status="000"
    last_body="Could not get a data-plane token: $token"
    return 1
  fi
  if ! out="$(curl -sS -m 60 -w '\n%{http_code}' -X PUT "$endpoint$path" \
    -H @<(printf 'Authorization: Bearer %s' "$token") -H 'Content-Type: application/json' \
    --data @<(printf '%s' "$body") 2>&1)"; then
    last_status="000"
    last_body="$out"
    return 1
  fi
  last_status="${out##*$'\n'}"
  last_body="${out%$'\n'*}"
  [[ "$last_status" =~ ^2 ]]
}

# Step 1
body='{"properties":{"incidentManagementConfiguration":{"type":"AzMonitor","connectionName":"azmonitor","connectionUrl":""}}}'
if out="$(az rest --method PATCH --url "$arm_base?api-version=$api_version" --body "$body" 2>&1)"; then
  ok 1
  sleep 30
else
  last_status="az"
  last_body="$out"
  fail 1
fi

# Step 2
plan_file="$repo_root/infra/sre-agent/response-plan.md"
instructions="$(<"$plan_file")"
instructions="${instructions//<owner>\/<repo>/$repository}"
subagent_ok=false
body="$(jq -n --arg instructions "$instructions" '{
    name: "incident-reporter",
    type: "ExtendedAgent",
    tags: [],
    properties: {
      instructions: $instructions,
      handoffDescription: "Investigates store-app exception alerts and opens a GitHub issue labeled sre-incident.",
      tools: ["RunAzCliReadCommands", "QueryAppInsightsUsingAppId", "QueryLogAnalyticsByWorkspaceId"],
      agentType: "Autonomous"
    }
  }')"
if data_plane_put "/api/v2/extendedAgent/agents/incident-reporter" "$body"; then
  subagent_ok=true
  ok 2
else
  fail 2
fi

# Step 3
handling_agent="incident-reporter"
if [[ "$subagent_ok" != true ]]; then
  handling_agent="default"
fi
enabled=true
platform="AzMonitor"
retried_platform=false
plan_ok=false
for attempt in 1 2 3 4; do
  body="$(jq -n --arg platform "$platform" --arg handler "$handling_agent" --argjson enabled "$enabled" '{
      name: "demo-store-exceptions",
      type: "IncidentFilter",
      tags: [],
      properties: {
        incidentPlatform: $platform,
        priorities: ["Sev2"],
        agentMode: "Autonomous",
        handlingAgent: $handler,
        isEnabled: $enabled
      }
    }')"
  if data_plane_put "/api/v2/extendedAgent/incidentFilters/demo-store-exceptions" "$body"; then
    plan_ok=true
    break
  fi
  if [[ "$last_status" == "400" && "$retried_platform" == false ]]; then
    retried_platform=true
    platform="AzureMonitor"
    continue
  fi
  if [[ "$attempt" -lt 4 ]]; then
    sleep 30
  fi
done
if [[ "$plan_ok" == true ]]; then
  ok 3
else
  fail 3
fi

# Steps 4 and 5
if [[ "$skip_github" == true ]]; then
  skipped+=("steps 4 and 5 (--skip-github)")
elif [[ -z "${SRE_AGENT_GITHUB_PAT:-}" ]]; then
  skipped+=("steps 4 and 5 (SRE_AGENT_GITHUB_PAT is not set)")
else
  body="$(jq -n '{AuthType: "Pat", Pat: env.SRE_AGENT_GITHUB_PAT}')"
  if data_plane_put "/api/v2/github/domains/github_com" "$body"; then
    ok 4
  else
    fail 4
  fi
  body="$(jq -n --arg name "$repo_name" --arg url "https://github.com/$repository" \
    '{name: $name, type: "CodeRepo", properties: {url: $url, type: "GitHub"}}')"
  if data_plane_put "/api/v2/repos/$repo_name" "$body"; then
    ok 5
  else
    fail 5
  fi
fi

echo
if [[ ${#skipped[@]} -gt 0 ]]; then
  for item in "${skipped[@]}"; do
    echo "Skipped $item"
  done
fi
if [[ ${#failed[@]} -gt 0 ]]; then
  echo "Failed steps. Do them by hand in the portal:"
  for n in "${failed[@]}"; do
    echo "  ${step_names[$n]}: docs/sre-agent.md, \"${step_names[$n]}\""
  done
  exit 1
fi
echo "All attempted steps succeeded."
